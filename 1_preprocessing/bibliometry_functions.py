import tqdm
import re
import csv
import pandas as pd
import math
import time
import requests
import pickle
import ast
import json
import numpy as np
import seaborn as sns
import matplotlib.pyplot as plt

# 1. Get articles

def get_url_institution(institution_ror, institution_lineage, publication_year=None):
    url = "https://api.openalex.org/works?filter="  # to filter the works
    filter_conditions = []

    if institution_ror:  # first way to filter, using ROR ID
        filter_ror = f"authorships.institutions.ror:{institution_ror[0]}"
        if len(institution_ror) > 1:
            for inst in institution_ror[1:]:
                filter_ror += f"|{inst}"
        filter_conditions.append(filter_ror)

    if institution_lineage:  # second way to filter, institutions affiliated with main institution
        filter_lineage = f"authorships.institutions.lineage:{institution_lineage[0]}"
        if len(institution_lineage) > 1:
            for inst in institution_lineage[1:]:
                filter_lineage += f"|{inst}"
        filter_conditions.append(filter_lineage)

    # Filtering articles between 1980 and 2024
    if publication_year:
        filter_conditions.append("publication_year:1980-2024")

    url += ",".join(filter_conditions)
    return url


def get_articles_url(url, output=True, fields_to_keep=None, file_name='articles.json', writing_mode='w', filter=False):
    per_page = 200
    cursor = '*'

    response = requests.get(f'{url}&per-page={per_page}&cursor={cursor}')
    if response.status_code == 200:
        total_count = response.json()['meta']['count']
    else:
        print(f'Failed to retrieve data: {response.status_code}')
        return []

    if output:
        pbar = tqdm.tqdm(total=total_count, desc='Retrieving articles', unit='articles')

    num_pages = (total_count // per_page) + 1

    with open(file_name, writing_mode, encoding='utf-8') as file:
        for i in range(num_pages):
            current_url = f'{url}&per-page={per_page}&cursor={cursor}'
            response = requests.get(current_url)
            if response.status_code == 200:
                data = response.json()
                for article in data['results']:
                    if filter and 'concepts' in article:
                        if not any(concept.get('display_name', '').lower() in ['general surgery', 'surgery'] and concept.get('level') == 1 for concept in article['concepts']):
                            continue  # Skip articles that don't match
                    
                    if fields_to_keep:
                        filtered_article = {field: article.get(field, None) for field in fields_to_keep}
                        file.write(json.dumps(filtered_article) + '\n')
                    else:
                        file.write(json.dumps(article) + '\n')

                if output:
                    pbar.update(len(data['results']))

                if 'meta' in data and 'next_cursor' in data['meta']:
                    cursor = data['meta']['next_cursor']
                else:
                    break
            elif response.status_code == 403:
                print('Rate limit reached. Waiting for 60 seconds before retrying...')
                time.sleep(60)
            else:
                print(f'Failed to retrieve data: {response.status_code}')
                break

    if output:
        pbar.close()
        print(f'Total articles retrieved: {total_count}')


def contains_search_term(text, search_terms):
    # Create a regex pattern by joining search terms with '|'
    pattern = '|'.join(term for term in search_terms)
    # Search for any of the terms in the text (case-insensitive)
    return bool(re.search(pattern, text, re.IGNORECASE))

def save_authors_to_json(authors, file_name="unique_authors.json"):
    try:
        with open(file_name, 'w') as json_file:
            json.dump(authors, json_file, indent=4)
        print(f'Data has been successfully written to {file_name}')
    except Exception as e:
        print(f'An error occurred while writing to the file: {e}')

def extract_unique_authors(file_name, hospitals_Strasbourg, institutions_Strasbourg):
    unique_authors = {}
    Strasbourg_authors=[]
    
    with open(file_name, 'r', encoding='utf-8') as file:
        for line in file:
            article = json.loads(line.strip())
            if 'authorships' in article:
                for authorship in article['authorships']:
                    if 'author' in authorship and 'id' in authorship['author'] and 'display_name' in authorship['author']:
                        author_id = authorship['author']['id'][-11:]  # Extract only the ID part in the OpenAlex URL
                        display_name = authorship['author']['display_name']
                        institutions = [institution['ror'] for institution in authorship.get('institutions', [])]
                        is_strasbourg_healthcare = any(institution in hospitals_Strasbourg for institution in institutions)
                        is_strasbourg = any(institution in institutions_Strasbourg for institution in institutions)
                        if 'id' in article:
                            article_ID = article['id'][21:]
                        if author_id not in unique_authors:
                            unique_authors[author_id] = {}
                            unique_authors[author_id]['display_name']=display_name

                        unique_authors[author_id][article_ID]={
                            'article_ID': article_ID,
                            'year': article['publication_year'],
                            'institutions': institutions,
                            'is_strasbourg_healthcare': is_strasbourg_healthcare,
                            'is_strasbourg': is_strasbourg
                        }
                        
                        if (author_id not in Strasbourg_authors) and (unique_authors[author_id][article_ID]['is_strasbourg']):
                            Strasbourg_authors.append(author_id)
                            unique_authors[author_id]['is_strasbourg']=True
                        
                        if (author_id not in Strasbourg_authors) and (unique_authors[author_id][article_ID]['is_strasbourg_healthcare']):
                            unique_authors[author_id]['is_strasbourg_healthcare']=True

    save_authors_to_json(unique_authors)
    return Strasbourg_authors

def get_url_author(author_id, publication_year=None):
    url = "https://api.openalex.org/works?filter="  # Base URL
    filter_conditions = []

    # Filtering by author ID(s)
    if author_id:
        filter_author = f"authorships.author.id:{author_id[0]}"
        if len(author_id) > 1:
            for aut in author_id[1:]:
                filter_author += f"|{aut}"
        filter_conditions.append(filter_author)

    # Filtering articles by publication year range (1980–2024)
    if publication_year:
        filter_conditions.append("publication_year:1980-2024")

    url += ",".join(filter_conditions)
    return url


def get_articles_author(author_ids, fields_to_keep=None,file_name='articles_author.json'):
    all_articles = []
    unique_article_ids = set()  # To keep track of unique article IDs
    total_authors = len(author_ids)
    with open(file_name, 'w', encoding='utf-8') as file:
        None
    pbar = tqdm.tqdm(total=total_authors, desc='Fetching articles for authors', unit='authors')
    for i in range(0,total_authors,100):
        #print(f'author {i + 1}/{total_authors}')
        url_author = get_url_author(author_ids[i:i+100],True)
        get_articles_url(url_author, output=False, fields_to_keep=fields_to_keep,file_name=file_name,writing_mode='a')
        pbar.update(100)
        
        # Add only unique articles
        #for article in articles_author:
         #   article_id = article['id']
          #  if article_id not in unique_article_ids:
           #     unique_article_ids.add(article_id)
            #    all_articles.append(article)

    #print(f'Total unique articles in json: {len(all_articles)}')
    print(f'Total number of authors: {len(author_ids)}')
    return all_articles

# 2. Preprocessing articles

def remove_duplicates(input_file):
    output_file = input_file[:-5] + "_no_duplicates.json"
    IDs = []
    
    with open(input_file, "r", encoding='utf-8') as infile, open(output_file, "w", encoding='utf-8') as outfile:
        in_i = 0
        out_i = 0
        
        # Wrap the infile in tqdm to add a progress bar
        for line in tqdm.tqdm(infile, desc="Processing articles"):
            article = json.loads(line.strip())
            article_id = article["id"]
            
            if article_id not in IDs:
                IDs.append(article_id)
                outfile.write(json.dumps(article) + '\n')
                out_i += 1
            
            in_i += 1
        
    print(f"\n{in_i - out_i} duplicates found\n{out_i} articles exported in the file '{output_file}'")

# this function builds the abstract, it helps to find constructions with many words
# get_abstract(doc['abstract_inverted_index']) if doc['abstract_inverted_index'] else None
def get_abstract(words):
    n = max({idx  for name in words for idx in words[name]})+1
    temp_list = [' ']*n
    for word in words:
        idxs = words[word]
        for idx in idxs:
            temp_list[idx] = word
    abstract = ' '.join(temp_list)
    return abstract

def contains_search_term(text, search_terms):
    # Create a regex pattern by joining search terms with '|'
    pattern = '|'.join(term for term in search_terms)
    # Search for any of the terms in the text (case-insensitive)
    return bool(re.search(pattern, text, re.IGNORECASE))

def list_search_term(text, search_terms):
    """Returns a list of standardized search terms found in the text."""
    
    # Convert text to lowercase for case-insensitive matching
    text = text.lower()

    # Create a mapping for standardized search terms
    standardized_results = set()

    for term in search_terms:
        # Use re.search to check if the term appears in the text
        if re.search(term, text, re.IGNORECASE):
            standardized_results.add(term)  # Add the standardized term

    return list(standardized_results)

def add_is_robotics_ai(input_file, robotics_terms, ai_terms):
    output_file = input_file[:-5] + "_categorised.json"

    with open(input_file, "r", encoding='utf-8') as infile, open(output_file, "w", encoding='utf-8') as outfile:
        # Wrap the loop with tqdm for progress tracking
        for line in tqdm.tqdm(infile, desc="Processing articles"):
            article = json.loads(line.strip())
            
            title = article.get("title", "") if article.get("title", "") else ""
            abstract = get_abstract(article.get("abstract_inverted_index", {})) if article.get("abstract_inverted_index", {}) else ""
        
            article["is_robotics"] = contains_search_term(title, robotics_terms) or contains_search_term(abstract, robotics_terms)
            article["is_ai"] = contains_search_term(title, ai_terms) or contains_search_term(abstract, ai_terms)
            
            outfile.write(json.dumps(article) + '\n')
        
    print(f"\nAI and Robotics categorization added to all articles in the file '{output_file}'")

# for each author find some information
def authors_infos(input_file, output_file='test.csv'):

    column_list = ['display_name',
                   'is_strasbourg',
                   'is_strasbourg_health',
                   'first_publication',
                   'total_publications',
                   'is_ai',
                   'total_ai',
                   'first_ai_use',
                   'first_ai_use_article',
                   'is_robotics',
                   'first_robot_use',
                   'first_robot_use_article',
                   'total_robotics'
                  ]
    
    # Initialize DataFrame with author_id as the index
    author_table = pd.DataFrame(data=None, columns=column_list)
    author_table.index.name = 'author_id'  # Set the index name
    
    with open('institutions_Strasbourg.json', "r", encoding='utf-8') as stras_file:
        institutions_Strasbourg = json.load(stras_file)
    with open('hospitals_Strasbourg.json', "r", encoding='utf-8') as stras_hospital_file:
        hospitals_Strasbourg = json.load(stras_hospital_file)

    with open(input_file, "r", encoding='utf-8') as infile:
        # Wrap the loop with tqdm for progress tracking
        for line in tqdm.tqdm(infile, desc="Processing articles"):
            article = json.loads(line.strip())
            if 'authorships' in article:
                for authorship in article['authorships']:
                    if 'author' in authorship and 'id' in authorship['author'] and 'display_name' in authorship['author']:
                        author_id = authorship['author']['id'][-11:]
                        if author_id not in author_table.index:
                            author_table.loc[author_id] = {
                                'display_name': authorship['author']['display_name'],
                                'is_strasbourg': None,
                                'is_strasbourg_health': None,
                                'first_publication': None,
                                'total_publications': 0,
                                'is_ai': None,
                                'first_ai_use': None,
                                'first_ai_use_article': None,
                                'total_ai': 0,
                                'is_robotics': None,
                                'first_robot_use': None,
                                'first_robot_use_article': None,
                                'total_robotics': 0
                            }
 
                        is_strasbourg = author_table.at[author_id, 'is_strasbourg']
                        is_strasbourg_health = author_table.at[author_id, 'is_strasbourg_health']
                        first_publication = author_table.at[author_id, 'first_publication']
                        total_publications = author_table.at[author_id, 'total_publications']
                        is_ai = author_table.at[author_id, 'is_ai']
                        first_ai_use = author_table.at[author_id, 'first_ai_use']
                        first_ai_use_article = author_table.at[author_id, 'first_ai_use_article']
                        total_ai = author_table.at[author_id, 'total_ai']
                        is_robotics = author_table.at[author_id, 'is_robotics']
                        first_robot_use = author_table.at[author_id, 'first_robot_use']
                        first_robot_use_article = author_table.at[author_id, 'first_robot_use_article']
                        total_robotics = author_table.at[author_id, 'total_robotics']

                        if is_strasbourg_health is not True:
                            institutions = [institution['ror'] for institution in authorship.get('institutions', [])]
                            is_strasbourg_health = any(institution in hospitals_Strasbourg for institution in institutions)
                            if is_strasbourg is not True:
                                is_strasbourg = any(institution in institutions_Strasbourg for institution in institutions)

                        if (first_publication is None) or (article["publication_year"] < first_publication):
                            first_publication = article["publication_year"]
                        
                        if 'is_ai' in article:
                            if (article['is_ai'] == True):
                                is_ai = True
                                total_ai = total_ai + 1
                                if (first_ai_use is None) or (article["publication_year"] < first_ai_use):
                                    first_ai_use = article["publication_year"]
                                    first_ai_use_article = article['id'][21:]
                            else: 
                                if is_ai is not True:
                                    is_ai = False
                        
                        if 'is_robotics' in article:
                            if (article['is_robotics'] == True):
                                is_robotics = True
                                total_robotics = total_robotics + 1
                                if (first_robot_use is None) or (article["publication_year"] < first_robot_use):
                                    first_robot_use = article["publication_year"]
                                    first_robot_use_article = article['id'][21:]
                            else: 
                                if is_robotics is not True:
                                    is_robotics = False

                        author_table.at[author_id, 'is_strasbourg'] = is_strasbourg
                        author_table.at[author_id, 'is_strasbourg_health'] = is_strasbourg_health
                        author_table.at[author_id, 'first_publication'] = first_publication
                        author_table.at[author_id, 'total_publications'] = total_publications + 1
                        author_table.at[author_id, 'is_ai'] = is_ai
                        author_table.at[author_id, 'first_ai_use'] = first_ai_use
                        author_table.at[author_id, 'first_ai_use_article'] = first_ai_use_article
                        author_table.at[author_id, 'total_ai'] = total_ai
                        author_table.at[author_id, 'is_robotics'] = is_robotics
                        author_table.at[author_id, 'first_robot_use'] = first_robot_use
                        author_table.at[author_id, 'first_robot_use_article'] = first_robot_use_article
                        author_table.at[author_id, 'total_robotics'] = total_robotics

    with open(output_file, "w", encoding='utf-8') as csv_file:
        author_table.to_csv(output_file, encoding='utf-8')  # Index is automatically included in the CSV
    print(f'Data of {author_table.shape[0]} authors has been successfully written to {output_file}')
    print(author_table.head(10))

    return author_table.index.tolist()

def history(input_json, output_csv):
    # Define the columns for the CSV
    column_list = ['article_id', 'year', 'author_id', 'is_ai', 'is_robotics', 'is_strasbourg', 'is_strasbourg_health']
    
    # Open the output CSV file for writing
    with open(output_csv, mode='w', encoding='utf-8', newline='') as file:
        writer = csv.DictWriter(file, fieldnames=column_list)
        writer.writeheader()  # Write the header row
        
        # Load Strasbourg-related institution data
        with open('institutions_Strasbourg.json', "r", encoding='utf-8') as stras_file:
            institutions_Strasbourg = json.load(stras_file)
        with open('hospitals_Strasbourg.json', "r", encoding='utf-8') as stras_hospital_file:
            hospitals_Strasbourg = json.load(stras_hospital_file)

        # Process articles and write rows directly to the CSV
        with open(input_json, "r", encoding='utf-8') as infile:
            for line in tqdm.tqdm(infile, desc="History"):
                article = json.loads(line.strip())

                # Check for necessary fields
                if 'id' in article and 'publication_year' in article and 'authorships' in article:
                    article_id = article['id'][21:]
                    year = article['publication_year']
                    is_ai = article.get('is_ai', False)  # Default to False if not present
                    is_robotics = article.get('is_robotics', False)  # Default to False if not present

                    # Process each authorship entry in the article
                    for authorship in article['authorships']:
                        if 'author' in authorship and 'id' in authorship['author']:
                            author_id = authorship['author']['id'][-11:]  # Extract the last 11 characters as author ID

                            # Check institutions for Strasbourg affiliation
                            institutions = [institution['ror'] for institution in authorship.get('institutions', [])]
                            is_strasbourg = any(institution in institutions_Strasbourg for institution in institutions)
                            is_strasbourg_health = any(institution in hospitals_Strasbourg for institution in institutions)

                            # Prepare the row
                            row = {
                                'article_id': article_id,
                                'year': year,
                                'author_id': author_id,
                                'is_ai': is_ai,
                                'is_robotics': is_robotics,
                                'is_strasbourg': is_strasbourg,
                                'is_strasbourg_health': is_strasbourg_health
                            }

                            # Write the row directly to the file
                            writer.writerow(row)

    print(f"History written to {output_csv}")

def locate_concepts(article, level=1):
    concept_list = [concept["display_name"] for concept in article.get("concepts", []) if concept.get("level") == level]
    return list(set(concept_list))

def export_words(input_file, robotics_terms, ai_terms):
    article_headers = ["article_id", "year", "robotics_words", "ai_words", "level1_concepts", "level2_concepts", "is_robotics", "is_ai", "is_surgery"]
    author_headers = ["author_id", "display_name", "article_id", "year","is_robotics", "is_ai", "is_surgery", "level1_concepts", "level2_concepts", "is_strasbourg", "is_strasbourg_health"]

    with open('institutions_Strasbourg.json', "r", encoding='utf-8') as stras_file:
        institutions_Strasbourg = json.load(stras_file)
    with open('hospitals_Strasbourg.json', "r", encoding='utf-8') as stras_hospital_file:
        hospitals_Strasbourg = json.load(stras_hospital_file)

    with open("D:/bibliometry_AI/article_words.csv", "w", newline='', encoding='utf-8') as article_file, open("D:/bibliometry_AI/authors_categorised.csv", "w",newline='', encoding='utf-8') as author_file:
        article_writer = csv.writer(article_file)
        article_writer.writerow(article_headers)
        author_writer = csv.writer(author_file)
        author_writer.writerow(author_headers)

        with open(input_file, "r", encoding="utf-8") as infile:
            for line in tqdm.tqdm(infile, desc="Processing articles"):
                article = json.loads(line.strip())

                if 'id' in article and 'publication_year' in article and 'authorships' in article:
                    article_id = article['id'][21:]
                    year = article['publication_year']
                    title = article.get("title", "") if article.get("title", "") else ""
                    abstract = get_abstract(article.get("abstract_inverted_index", {})) if article.get("abstract_inverted_index", {}) else ""
                    robotics_words = list(set(list_search_term(title, robotics_terms) + list_search_term(abstract, robotics_terms)))
                    ai_words = list(set(list_search_term(title, ai_terms) + list_search_term(abstract, ai_terms)))
                    level1_concepts = locate_concepts(article,1)
                    level2_concepts = locate_concepts(article,2)

                    is_robotics = contains_search_term(title, robotics_terms) or contains_search_term(abstract, robotics_terms)
                    is_ai = contains_search_term(title, ai_terms) or contains_search_term(abstract, ai_terms)
                    is_surgery = any( contains_search_term(" ".join(level1_concepts).lower(),term) for term in ["surgery", "general surgery"])
                    article_writer.writerow([article_id, year, robotics_words, ai_words, level1_concepts, level2_concepts, is_robotics, is_ai, is_surgery])

                    for authorship in article['authorships']:
                        if 'author' in authorship and 'id' in authorship['author']:
                            author_id = authorship['author']['id'][-11:]  # Extract the last 11 characters as author ID
                            display_name = authorship['author']["display_name"]

                            # Check institutions for Strasbourg affiliation
                            institutions = [institution['ror'] for institution in authorship.get('institutions', [])]
                            is_strasbourg = any(institution in institutions_Strasbourg for institution in institutions)
                            is_strasbourg_health = any(institution in hospitals_Strasbourg for institution in institutions)

                            author_writer.writerow([author_id, display_name, article_id, year, is_robotics, is_ai, is_surgery, level1_concepts, level2_concepts, is_strasbourg, is_strasbourg_health])

    print(f"Information written to 'D:/bibliometry_AI/article_words.csv' and 'D:/bibliometry_AI/authors_categorised.csv'")

def top_words_per_year(input_file, nb_words=5):
    df = pd.read_csv(input_file, index_col=0)  # Ensure years are treated as index
    df.index.name = 'year'
    
    # Create a new DataFrame with correctly labeled columns
    top_words_per_year = pd.DataFrame(index=df.index, columns=[f"Top_{i+1}" for i in range(nb_words)])
    
    # Iterate over each year
    for year in df.index:
        top_words = df.loc[year].sort_values(ascending=False)  # Sort by occurrences
        top_words = top_words[top_words > 0].head(nb_words)  # Remove words with zero occurrences
        
        # Store the words correctly in "Top_X" columns
        for i, (word, count) in enumerate(zip(top_words.index, top_words.values)):
            top_words_per_year.at[year, f"Top_{i+1}"] = f"{word} ({count})"
    
    return top_words_per_year

def authors_infos_from_history(input_file, output_file='test.csv'):

    column_list = ['display_name',
                   'is_strasbourg',
                   'is_strasbourg_health',
                   'first_publication',
                   'total_publications',
                   'is_ai',
                   'total_ai',
                   'first_ai_use',
                   'first_ai_use_article',
                   'is_robotics',
                   'total_robotics',
                   'first_robot_use',
                   'first_robot_use_article',
                   'is_ai_robotics',
                   'total_ai_robotics',
                   'first_ai_robot_use',
                   'first_ai_robot_use_article',
                   'is_surgery',
                   'total_surgery',
                   'first_surgery_use',
                   'first_surgery_use_article'
                  ]
    
    reader = pd.read_csv(input_file)
    authors_list = reader['author_id'].unique()
    
    # Initialize DataFrame with author_id as the index
    author_table = pd.DataFrame(data=None, index = authors_list, columns=column_list).fillna(0)
    author_table.index.name = 'author_id'  # Set the index name
    
    for _, row in tqdm.tqdm(reader.iterrows(), total=len(reader), desc="Processing History"):
        author_id = row['author_id']
        display_name = row['display_name']

        # locate information in the table
        is_strasbourg = author_table.at[author_id, 'is_strasbourg']
        is_strasbourg_health = author_table.at[author_id, 'is_strasbourg_health']
        first_publication = author_table.at[author_id, 'first_publication']
        total_publications = author_table.at[author_id, 'total_publications']
        
        is_ai = author_table.at[author_id, 'is_ai']
        total_ai = author_table.at[author_id, 'total_ai']
        first_ai_use = author_table.at[author_id, 'first_ai_use']
        first_ai_use_article = author_table.at[author_id, 'first_ai_use_article']
        
        is_robotics = author_table.at[author_id, 'is_robotics']
        total_robotics = author_table.at[author_id, 'total_robotics']
        first_robot_use = author_table.at[author_id, 'first_robot_use']
        first_robot_use_article = author_table.at[author_id, 'first_robot_use_article']
        
        is_ai_robotics = author_table.at[author_id, 'is_ai_robotics']
        total_ai_robotics = author_table.at[author_id, 'total_ai_robotics']
        first_ai_robot_use = author_table.at[author_id, 'first_ai_robot_use']
        first_ai_robot_use_article = author_table.at[author_id, 'first_ai_robot_use_article']

        is_surgery = author_table.at[author_id, 'is_surgery']
        total_surgery = author_table.at[author_id, 'total_surgery']
        first_surgery_use = author_table.at[author_id, 'first_surgery_use']
        first_surgery_use_article = author_table.at[author_id, 'first_surgery_use_article']
        
        if is_strasbourg_health is not True:
            is_strasbourg_health = row['is_strasbourg_health']
        if is_strasbourg is not True:
            is_strasbourg = row['is_strasbourg']

        if (first_publication < 1980) or (row["year"] < first_publication):
            first_publication = row["year"]

        if (row['is_ai'] == True):
            is_ai = True
            total_ai = total_ai + 1
            if (first_ai_use < 1980) or (row["year"] < first_ai_use):
                first_ai_use = row["year"]
                first_ai_use_article = row["article_id"]
        else: 
            if is_ai is not True:
                is_ai = False


        if (row['is_robotics'] == True):
            is_robotics = True
            total_robotics = total_robotics + 1
            if (first_robot_use < 1980) or (row["year"] < first_robot_use):
                first_robot_use = row["year"]
                first_robot_use_article = row["article_id"]
        else: 
            if is_robotics is not True:
                is_robotics = False

        if (row['is_ai'] == True and  row['is_robotics'] == True): # is_ai_robotics
            is_ai_robotics = True
            total_ai_robotics = total_ai_robotics + 1
            if (first_ai_robot_use < 1980) or (row["year"] < first_ai_robot_use):
                first_ai_robot_use = row["year"]
                first_ai_robot_use_article = row["article_id"]
        else: 
            if is_ai_robotics is not True:
                is_ai_robotics = False
        
        if (row['is_surgery'] == True):
            is_surgery = True
            total_surgery = total_surgery + 1
            if (first_surgery_use < 1980) or (row["year"] < first_surgery_use):
                first_surgery_use = row["year"]
                first_surgery_use_article = row["article_id"]
        else: 
            if is_surgery is not True:
                is_surgery = False

        new_row = [display_name,
                   is_strasbourg,
                   is_strasbourg_health,
                   first_publication,
                   total_publications+1,
                   is_ai,
                   total_ai,
                   first_ai_use,
                   first_ai_use_article,
                   is_robotics,
                   total_robotics,
                   first_robot_use,
                   first_robot_use_article,
                   is_ai_robotics,
                   total_ai_robotics,
                   first_ai_robot_use,
                   first_ai_robot_use_article,
                   is_surgery,
                   total_surgery,
                   first_surgery_use,
                   first_surgery_use_article
                  ]

        author_table.loc[author_id] = new_row
        
    author_table.to_csv(output_file, encoding='utf-8')
    print(f'Data of {author_table.shape[0]} authors has been successfully written to {output_file}')
    print(author_table.head(10))

    return author_table.index

def aggregate_by_concept(reader, output_file='D:/bibliometry_AI/concepts_occurrences.csv',level="level2_concepts", column_list=set(), use_other_category=True):
    years = np.arange(1980, 2025)
    #concepts_list = pd.read_csv('D:/bibliometry_AI/concepts_surgery_level2.csv')
    #known_concepts = set(concepts_list['concept_name'])  # Store known words for fast lookup

    # Initialize dataframe with existing concepts
    concepts_occurrences = pd.DataFrame(columns=list(column_list), index=years).fillna(0)

    # If using an "Other" category, initialize the column
    if use_other_category:
        concepts_occurrences["Other"] = 0

    # Store new occurrences separately
    new_counts = {}

    # Iterate through rows with tqdm for progress tracking
    for _, row in tqdm.tqdm(reader.iterrows(), total=len(reader), desc="Counting occurrences"):
        year = row["year"]

        if year in concepts_occurrences.index:
            surgery_words = ast.literal_eval(row[level])

            for surgery_word in surgery_words:
                if surgery_word in column_list:
                    concepts_occurrences.loc[year, surgery_word] += 1
                else:
                    if use_other_category:
                        concepts_occurrences.loc[year, "Other"] += 1
                    else:
                        if surgery_word not in new_counts:
                            new_counts[surgery_word] = pd.Series(0, index=years)  # Create series with correct index
                        new_counts[surgery_word][year] += 1  # Update occurrence count

    # **Add new columns with actual data**
    if not use_other_category and new_counts:
        new_counts_df = pd.DataFrame(new_counts)
        concepts_occurrences = pd.concat([concepts_occurrences, new_counts_df], axis=1)

    concepts_occurrences.to_csv(output_file)
    print(f"The information has been successfully written to {output_file}")

def top_words_overall(input_data, nb_words=5):
    # Check if input is a DataFrame or a file path
    if isinstance(input_data, str):  # If it's a file path
        df = pd.read_csv(input_data, index_col=0)
    elif isinstance(input_data, pd.DataFrame):  # If it's a DataFrame
        df = input_data.copy()
    else:
        raise ValueError("input_data must be either a file path (string) or a pandas DataFrame.")
    
    total_counts = df.sum(axis=0)  # Sum occurrences across all years
    top_words = total_counts.sort_values(ascending=False).head(nb_words)  # Get top words

    return pd.DataFrame({'Word': top_words.index, 'Count': top_words.values})