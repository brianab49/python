# Search terms for robotics:
robotics_terms = [
    # general terms
    "manipulator",
    "robot(?:ic)?[- ]?system", # robot system, robotic system
    #"robot", # not sure, peut inclure des choses dans plein de domaines autres que la chirurgie
    "robot(?:ic)?[- ]?arm",
    #specific terms
    "robot(?:ic)?[- ]?assist(?:ance|ed|ant)?", # robotic assistance, robot-assisted, robotic assistant
    "robot(?:ic|ics|ically)?[- ]?manipulat(?:or|ed)", # robot manipulator, robotic manipulator, robotics manipulator, robotically manipulated
    "surg(?:ical|ery)?[- ]?robot(?:ics)?", # surgical robot, surgery robotics
    "robot(?:ic)?[- ]?device", # robot device, robotic device
    "medical[- ]?robot",
    "telerobot", # telerobotics
    "robot(?:ic|ics)?[- ]?(?:surgery|surgical|in surgery)", # robotic surgery, robotics surgical, robot in surgery, robotic surgical system
    "robot(?:ic|ics)?[- ][aA-zZ]*ing", #robot/robotic/robotics and an action verb finishing in 'ing'
    "data[- ]?driven[- ]?surg(?:ery|ical)?", # data-driven surgery, datadriven surgical procedure
    "digital surg(?:ery|ical)?", # comme data-driven, plus large que robotiquem inclut AI
    "robot(?:s|ic)?[- ]?platform", # robots platform, robotic platform
    "robot(?:ic)?[- ]?laparoscop", # robot laparoscope, robot laparoscopy, robotic laparoscope
    "colaborative robots",
    "cobot", # short for collaborative robots
    "computer[- ]?assisted[- ]?surgery", # computer assisted surgery, computer-assisted surgery, computerassisted surgery
    "minimally invasive robotic surgery",
    "robot(?:ic)?[- ]?workflow"
]
# COMPANY RELATED SEARCH TERMS
robotics_terms_companies = [
    "da[- .]?vinci[- ]?surg(?:ery|ical)?", # DaVinci Surgical system, Da Vinci surgical robot
    "da[- .]?vinci[- ]?system", # DaVinci system for surgery
    "da[- .]?vinci[- ]?robot",
    "intuitive surgical",
    "intuitive[- ]?robotics",
    #"da[- .]?vinci", #only if all articles are from Healthcare strasbourg
    #"Cyber.?knife",
    "medrobotic(?:s)?[- ]?flex", # medrobotics flex, medrobotic flex
    "flex[- ]?robotic(?:s)?[- ]?system",
    "mako[- ]?robotic[- ]?arm", # mako robotic-arm assisted surgery
    "stryker.mako",
    "mako[- ]?surgical[- ]?robot",
    "senhance",
    "cor.?path grx",
    "mazor x stealth",
    "excelsius.?gps",
    "globus excelsius",
    "zimmer.?biomet rosa", # ajouter d'autre dérivations?
    "rosa[- ]?robotic[- ]?system",
    "tsolution one",
    "robodoc",
    "ion endo.?luminal system",
    "versius",
    "sport surgical system",
    "endoassist",
    "viky ep",
    "viky endoscope position", # viky endoscope positioning robot
    "endoscope positioner viky"
]
robotics_terms.extend(robotics_terms_companies)

# Search terms for AI:
ai_terms = [
    "neural network",
    "machine learning",
    "deep learning",
    "artificial intelligence",
    "artificial neural network",
    "vector machine",
    "support vector machine",
    "convolutional neural network",
    "deep neural network",
    "random forest",
    "reinforcement learning",
    "supervised learning",
    "k-means",
    "natural language processing",
    "markovian",
    "recurrent neural network",
    "bayesian network",
    "transfer learning",
    "backpropagation",
    "adversarial network",
    "autoencoder",
    "generative adversarial network",
    "unsupervised learning",
    "deep convolutional neural network",
    "support vector regression",
    "regression tree",
    "stochastic gradient",
    "multi-layer perceptron",
    "q-learning",
    "semi-supervised learning",
    "ensemble learning",
    "latent dirichlet allocation",
    "bayesian learning",
    "long short term memory",
    "natural language understanding",
    "variational inference",
    "latent semantic analysis",
    "deep belief network",
    "kernel learning",
    "natural language generation",
    "hebbian learning",
    "instance-based learning",
    "nearest neighbour algorithm",
    "neural turing",
    "neural turing machine",
    "extreme machine learning",
    "adaboost",
    "adaptive boosting",
    "brownboost",
    "evolutionary algorithm",
    "differential evolution algorithm",
    "evolutionary algorithm",
    "genetic algorithm",
    "genetic programming",
    "gradient boosting",
    "gradient tree boosting",
    "gravitational search algorithm",
    "logitboost",
    "lpboost",
    "madaboost",
    "memetic algorithm",
    "policy gradient methods",
    "rankboost",
    "relational learning",
    "statistical relational learning",
    "swarm optimisation",
    "particle swarm optimisation",
    "temporal difference learning",
    "totalboost",
    "xgboost",
    "Wasserstein GAN",
    "generative artificial intelligence",
    "retrieval augmented generation",
    "generative adversarial network",
    "multilingual language model",
    "large language model",
    "generative pre-trained transformer",
    "instruction model",
    "QH-Smart Gemini",
    "small language model",
    "statistical language model",
    "family of large-language models",
    "multimodal large language model",
    "large action model",
    "masked language model",
    "language model",
    "deep generative model",
    "flow-based generative model",
    "text-to-image model",
    "text-to-video model",
    "artificial intelligence image scaling technology",
    "stochastic block model",
    "Latent Dirichlet allocation",
    "image model",
    "ALBERT",
    "vision transformer",
    "diffusion model",
    "Bidirectional Encoder Representations from Transformer",
    "RoBERTa",
    "transformer"
]