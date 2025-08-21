This folder gets information from OpenAlex through the api. It processes the information to build the first list of authors from Strasbourg. Then the sql documents were run un BigWuery to create a table containing the information on all the authors from Strasbourg and their collaborators.

1) gets the list of publications by the authors in Strasbourg

2) removes duplicates, adds is_robotics, is_ai

3) extracting search terms and concepts which are used to understand the sample

4) create a table containing all the history of publication of Strasbourg authors and their collaborators

5) removes duplicates in the history table

6) create a table with all the information on the authors frfom strasbourg and their collaborators