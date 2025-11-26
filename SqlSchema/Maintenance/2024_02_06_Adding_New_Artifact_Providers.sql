DECLARE @newProviders NVARCHAR(MAX) = N'[
    {
        "providerCode": "3cloud",
        "providerId": 61253,
        "providerName": "3Cloud",
        "providerType": "Video"
    },
    {
        "providerCode": "adammarczakyt",
        "providerId": 61111,
        "providerName": "Adam Marczak",
        "providerType": "Video"
    },
    {
        "providerCode": "adobeanalytics",
        "providerId": 61260,
        "providerName": "Adobe Analytics",
        "providerType": "Video"
    },
    {
        "providerCode": "aleksandarpopovic",
        "providerId": 61247,
        "providerName": "Aleksandar Popovic",
        "providerType": "Video"
    },
    {
        "providerCode": "allaboutai",
        "providerId": 61242,
        "providerName": "All About AI",
        "providerType": "Video"
    },
    {
        "providerCode": "analyticsexcellence",
        "providerId": 60925,
        "providerName": "Analytics Excellence",
        "providerType": "Video"
    },
    {
        "providerCode": "anantcorp",
        "providerId": 61254,
        "providerName": "Anant Corp",
        "providerType": "Video"
    },
    {
        "providerCode": "awsportsmouthusergroup",
        "providerId": 60916,
        "providerName": "AWS Portsmouth User Group",
        "providerType": "Video"
    },
    {
        "providerCode": "beabetterdev",
        "providerId": 60923,
        "providerName": "Be A Better Dev",
        "providerType": "Video"
    },
    {
        "providerCode": "behindthereview",
        "providerId": 61480,
        "providerName": "Behind the Review",
        "providerType": "Podcast"
    },
    {
        "providerCode": "business",
        "providerId": 61501,
        "providerName": "Business",
        "providerType": "Article"
    },
    {
        "providerCode": "businessenglishpod",
        "providerId": 61145,
        "providerName": "Business English Pod",
        "providerType": "Video"
    },
    {
        "providerCode": "cisco",
        "providerId": 61043,
        "providerName": "Cisco",
        "providerType": "Article"
    },
    {
        "providerCode": "codingtech",
        "providerId": 60919,
        "providerName": "Coding Tech",
        "providerType": "Video"
    },
    {
        "providerCode": "combiomooc",
        "providerId": 61281,
        "providerName": "Combio MOOC",
        "providerType": "Video"
    },
    {
        "providerCode": "conduktor",
        "providerId": 60914,
        "providerName": "Conduktor",
        "providerType": "Video"
    },
    {
        "providerCode": "confluent",
        "providerId": 60924,
        "providerName": "Confluent",
        "providerType": "Video"
    },
    {
        "providerCode": "customerservicerevolution",
        "providerId": 60824,
        "providerName": "Customer Service Revolution",
        "providerType": "Podcast"
    },
    {
        "providerCode": "dataversity",
        "providerId": 61307,
        "providerName": "DATAVERSITY",
        "providerType": "Video"
    },
    {
        "providerCode": "davidlanger",
        "providerId": 61244,
        "providerName": "David Langer",
        "providerType": "Video"
    },
    {
        "providerCode": "ddileadership480",
        "providerId": 60977,
        "providerName": "DDI | THE LEADERSHIP 480",
        "providerType": "Podcast"
    },
    {
        "providerCode": "digitalmarketing",
        "providerId": 60818,
        "providerName": "The Digital Marketing Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "dirtymoney",
        "providerId": 61488,
        "providerName": "Dirty Money",
        "providerType": "Podcast"
    },
    {
        "providerCode": "dotnet",
        "providerId": 61109,
        "providerName": "dotent",
        "providerType": "Video"
    },
    {
        "providerCode": "drdanielsoper",
        "providerId": 61259,
        "providerName": "Dr. Daniel Soper",
        "providerType": "Video"
    },
    {
        "providerCode": "dxpai",
        "providerId": 61278,
        "providerName": "DXP AI",
        "providerType": "Video"
    },
    {
        "providerCode": "earnyourhappy",
        "providerId": 61509,
        "providerName": "Earn Your Happy",
        "providerType": "Podcast"
    },
    {
        "providerCode": "econometricscausalityandcodingwithdrhk",
        "providerId": 61241,
        "providerName": "Econometrics, Causality, and Coding with Dr. HK",
        "providerType": "Video"
    },
    {
        "providerCode": "englishclass101",
        "providerId": 61146,
        "providerName": "Learn English with EnglishClass101.com",
        "providerType": "Video"
    },
    {
        "providerCode": "englishwithlucy",
        "providerId": 61148,
        "providerName": "English with Lucy",
        "providerType": "Video"
    },
    {
        "providerCode": "engvidadam",
        "providerId": 61144,
        "providerName": "Adam’s English Lessons",
        "providerType": "Video"
    },
    {
        "providerCode": "engvidemma",
        "providerId": 61142,
        "providerName": "English with Emma",
        "providerType": "Video"
    },
    {
        "providerCode": "engvidronnie",
        "providerId": 61143,
        "providerName": "English with Ronnie",
        "providerType": "Video"
    },
    {
        "providerCode": "entrepreneur",
        "providerId": 61496,
        "providerName": "Entrepreneur",
        "providerType": "Article"
    },
    {
        "providerCode": "entrepreneurelevatorpitch",
        "providerId": 61493,
        "providerName": "Entrepreneur Elevator Pitch",
        "providerType": "Podcast"
    },
    {
        "providerCode": "entrepreneurweekly",
        "providerId": 61505,
        "providerName": "Entrepreneur Weekly",
        "providerType": "Podcast"
    },
    {
        "providerCode": "exadelinc",
        "providerId": 60915,
        "providerName": "Exadel, Inc.",
        "providerType": "Video"
    },
    {
        "providerCode": "failingforward",
        "providerId": 60917,
        "providerName": "Failing Forward",
        "providerType": "Video"
    },
    {
        "providerCode": "fastbitembeddedbrainacademy",
        "providerId": 61250,
        "providerName": "Fastbit Embedded Brain Academy",
        "providerType": "Video"
    },
    {
        "providerCode": "fastcompanydigest",
        "providerId": 61511,
        "providerName": "Fast Company Digest",
        "providerType": "Podcast"
    },
    {
        "providerCode": "forresterthecxcast",
        "providerId": 61494,
        "providerName": "Forrester The CX Cast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "forresterwhatitmeans",
        "providerId": 61486,
        "providerName": "Forrester What It Means",
        "providerType": "Podcast"
    },
    {
        "providerCode": "franchising101",
        "providerId": 61479,
        "providerName": "The Franchising 101",
        "providerType": "Podcast"
    },
    {
        "providerCode": "fuelingcreativityineducation",
        "providerId": 60822,
        "providerName": "Fueling Creativity in Education",
        "providerType": "Podcast"
    },
    {
        "providerCode": "gavinlon",
        "providerId": 61110,
        "providerName": "Gavin Lon",
        "providerType": "Video"
    },
    {
        "providerCode": "getarealjob",
        "providerId": 61515,
        "providerName": "Get A Real Job",
        "providerType": "Podcast"
    },
    {
        "providerCode": "golangdojo",
        "providerId": 60911,
        "providerName": "Golang Dojo",
        "providerType": "Video"
    },
    {
        "providerCode": "googletechtalks",
        "providerId": 61251,
        "providerName": "Google TechTalks",
        "providerType": "Video"
    },
    {
        "providerCode": "gritrisingwithtrentbryson",
        "providerId": 61490,
        "providerName": "Grit Rising with Trent Bryson",
        "providerType": "Podcast"
    },
    {
        "providerCode": "habitsandhustle",
        "providerId": 61477,
        "providerName": "Habits and Hustle",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrazeemazharsexponentialview",
        "providerId": 61484,
        "providerName": "HBR Exponential View",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrcoachingrealleaders",
        "providerId": 61499,
        "providerName": "HBR Coaching Real Leaders",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrcoldcall",
        "providerId": 61507,
        "providerName": "HBR Cold Call",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrdearhbr",
        "providerId": 61483,
        "providerName": "Dear HBR",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrnewhere",
        "providerId": 61492,
        "providerName": "HBR New Here",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbronleadership",
        "providerId": 61472,
        "providerName": "HBR On Leadership",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbronstrategy",
        "providerId": 61503,
        "providerName": "HBR On Strategy",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hbrwomenatwork",
        "providerId": 61481,
        "providerName": "HBR Women at Work",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hitthegroundrunning",
        "providerId": 61478,
        "providerName": "Hit the Ground Running",
        "providerType": "Podcast"
    },
    {
        "providerCode": "howsuccesshappens",
        "providerId": 61514,
        "providerName": "How Success Happens",
        "providerType": "Podcast"
    },
    {
        "providerCode": "hubitproject",
        "providerId": 61243,
        "providerName": "HubIT Project",
        "providerType": "Video"
    },
    {
        "providerCode": "ibm",
        "providerId": 61081,
        "providerName": "IBM",
        "providerType": "Article"
    },
    {
        "providerCode": "icicidirect",
        "providerId": 61374,
        "providerName": "ICICI Direct",
        "providerType": "Video"
    },
    {
        "providerCode": "idigress",
        "providerId": 60823,
        "providerName": "iDigress",
        "providerType": "Podcast"
    },
    {
        "providerCode": "iitmadrasbsdegreeprogramme",
        "providerId": 61257,
        "providerName": "IIT Madras - B.S. Degree Programme",
        "providerType": "Video"
    },
    {
        "providerCode": "iitroorkeejuly2018",
        "providerId": 61269,
        "providerName": "IIT Roorkee July 2018",
        "providerType": "Video"
    },
    {
        "providerCode": "imurgencelearning",
        "providerId": 61282,
        "providerName": "Imurgence Learning",
        "providerType": "Video"
    },
    {
        "providerCode": "informaticasupport",
        "providerId": 61273,
        "providerName": "Informatica Support",
        "providerType": "Video"
    },
    {
        "providerCode": "insidecloudandsecurity",
        "providerId": 61275,
        "providerName": "Inside Cloud and Security",
        "providerType": "Video"
    },
    {
        "providerCode": "instituteofhighperformancecomputing",
        "providerId": 61248,
        "providerName": "Institute of High Performance Computing",
        "providerType": "Video"
    },
    {
        "providerCode": "intricity101",
        "providerId": 61267,
        "providerName": "intricity101",
        "providerType": "Video"
    },
    {
        "providerCode": "intuitivecustomer",
        "providerId": 60814,
        "providerName": "The Intuitive Customer",
        "providerType": "Podcast"
    },
    {
        "providerCode": "itechanalyticsolutions",
        "providerId": 61280,
        "providerName": "iTech Analytic Solutions",
        "providerType": "Video"
    },
    {
        "providerCode": "johannes",
        "providerId": 61283,
        "providerName": "Johannes 4GNU_Linux",
        "providerType": "Video"
    },
    {
        "providerCode": "kaekaeeducationseries",
        "providerId": 61264,
        "providerName": "Kae Kae Education Series",
        "providerType": "Video"
    },
    {
        "providerCode": "kahandatasolutions",
        "providerId": 61268,
        "providerName": "Kahan Data Solutions",
        "providerType": "Video"
    },
    {
        "providerCode": "kantancoding",
        "providerId": 60922,
        "providerName": "Kantan Coding",
        "providerType": "Video"
    },
    {
        "providerCode": "launchyourbusiness",
        "providerId": 61491,
        "providerName": "Launch Your Business",
        "providerType": "Podcast"
    },
    {
        "providerCode": "lbsocial",
        "providerId": 61249,
        "providerName": "LBSocial",
        "providerType": "Video"
    },
    {
        "providerCode": "leaderonomics",
        "providerId": 61406,
        "providerName": "Leaderonomics",
        "providerType": "Article"
    },
    {
        "providerCode": "leadersininnovation",
        "providerId": 61489,
        "providerName": "Leaders in Innovation",
        "providerType": "Podcast"
    },
    {
        "providerCode": "learnwitharif",
        "providerId": 61263,
        "providerName": "Learn With Arif",
        "providerType": "Video"
    },
    {
        "providerCode": "learnwithudemycourse",
        "providerId": 61245,
        "providerName": "Learn With Udemy Course",
        "providerType": "Video"
    },
    {
        "providerCode": "marketingwithbrendonburchard",
        "providerId": 61487,
        "providerName": "Marketing with Brendon Burchard",
        "providerType": "Video"
    },
    {
        "providerCode": "markkeith",
        "providerId": 61266,
        "providerName": "Mark Keith",
        "providerType": "Video"
    },
    {
        "providerCode": "mathematicalphysicalandlifesciencesdivision",
        "providerId": 61262,
        "providerName": "Mathematical, Physical and Life Sciences Division",
        "providerType": "Video"
    },
    {
        "providerCode": "michelvanbiezen",
        "providerId": 61270,
        "providerName": "Michel van Biezen",
        "providerType": "Video"
    },
    {
        "providerCode": "mindtools",
        "providerId": 61500,
        "providerName": "Mind Tools",
        "providerType": "Article"
    },
    {
        "providerCode": "mitdistributedsystems",
        "providerId": 61029,
        "providerName": "MIT : Distributed Systems",
        "providerType": "Video"
    },
    {
        "providerCode": "mitsloan",
        "providerId": 61502,
        "providerName": "MIT Sloan School of Management",
        "providerType": "Article"
    },
    {
        "providerCode": "mostinnovativecompanies",
        "providerId": 61508,
        "providerName": "Most Innovative Companies",
        "providerType": "Podcast"
    },
    {
        "providerCode": "motivationwithbrendonburchard",
        "providerId": 61512,
        "providerName": "Motivation With Brendon Burchard",
        "providerType": "Podcast"
    },
    {
        "providerCode": "mylesson",
        "providerId": 61246,
        "providerName": "My Lesson",
        "providerType": "Video"
    },
    {
        "providerCode": "nalinijagtap",
        "providerId": 61265,
        "providerName": "Nalini Jagtap",
        "providerType": "Video"
    },
    {
        "providerCode": "nicjackson",
        "providerId": 60913,
        "providerName": "Nic Jackson",
        "providerType": "Video"
    },
    {
        "providerCode": "nptelnociitm",
        "providerId": 61255,
        "providerName": "NPTEL-NOC IITM",
        "providerType": "Video"
    },
    {
        "providerCode": "perpetualtraffic",
        "providerId": 60813,
        "providerName": "Perpetual Traffic Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "portermetrics",
        "providerId": 61113,
        "providerName": "Porter Metrics",
        "providerType": "Video"
    },
    {
        "providerCode": "problemsolvers",
        "providerId": 61498,
        "providerName": "Problem Solvers",
        "providerType": "Podcast"
    },
    {
        "providerCode": "profdringmorrisriedel",
        "providerId": 61271,
        "providerName": "Prof Dr - Ing Morris Riedel",
        "providerType": "Video"
    },
    {
        "providerCode": "programmingtechie",
        "providerId": 61013,
        "providerName": "Programming Techie",
        "providerType": "Video"
    },
    {
        "providerCode": "rachelsenglish",
        "providerId": 61147,
        "providerName": "Rachel''s English",
        "providerType": "Video"
    },
    {
        "providerCode": "redis",
        "providerId": 60920,
        "providerName": "Redis",
        "providerType": "Video"
    },
    {
        "providerCode": "restaurantinfluencers",
        "providerId": 61473,
        "providerName": "Restaurant Influencers",
        "providerType": "Podcast"
    },
    {
        "providerCode": "revenuemarketingreport",
        "providerId": 60817,
        "providerName": "The Revenue Marketing Report",
        "providerType": "Podcast"
    },
    {
        "providerCode": "royalstatsoc",
        "providerId": 61256,
        "providerName": "RoyalStatSoc",
        "providerType": "Video"
    },
    {
        "providerCode": "rubenugarte",
        "providerId": 61115,
        "providerName": "Ruben Ugarte",
        "providerType": "Video"
    },
    {
        "providerCode": "scaleyourcode",
        "providerId": 60918,
        "providerName": "Scale Your Code",
        "providerType": "Video"
    },
    {
        "providerCode": "scientificprogrammingschool",
        "providerId": 61022,
        "providerName": "Scientific Programming School",
        "providerType": "Video"
    },
    {
        "providerCode": "serverlessland",
        "providerId": 60912,
        "providerName": "Serverless Land",
        "providerType": "Video"
    },
    {
        "providerCode": "shadyverse",
        "providerId": 61274,
        "providerName": "Shadyverse",
        "providerType": "Video"
    },
    {
        "providerCode": "siakanani",
        "providerId": 61112,
        "providerName": "Siavash Kanani (Ahmad)",
        "providerType": "Video"
    },
    {
        "providerCode": "sitdownstartup",
        "providerId": 61482,
        "providerName": "Sit Down Startup",
        "providerType": "Podcast"
    },
    {
        "providerCode": "sniavideo",
        "providerId": 61276,
        "providerName": "SNIAVideo",
        "providerType": "Video"
    },
    {
        "providerCode": "stanford",
        "providerId": 61279,
        "providerName": "Stanford",
        "providerType": "Video"
    },
    {
        "providerCode": "stevehook",
        "providerId": 60921,
        "providerName": "Steve Hook",
        "providerType": "Video"
    },
    {
        "providerCode": "straightupwithtrentshelton",
        "providerId": 61513,
        "providerName": "The Trent Shelton Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "supercreativity",
        "providerId": 60821,
        "providerName": "The Super Creative Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "TedEd",
        "providerId": 61474,
        "providerName": "TedEd",
        "providerType": "Article"
    },
    {
        "providerCode": "thatwillneverwork",
        "providerId": 61475,
        "providerName": "That Will Never Work",
        "providerType": "Podcast"
    },
    {
        "providerCode": "theaccidentalcreative",
        "providerId": 60815,
        "providerName": "The Accidental Creative with Todd Henry",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thebossbabepodcast",
        "providerId": 61510,
        "providerName": "the bossbabe podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "theclickreader",
        "providerId": 61252,
        "providerName": "The Click Reader",
        "providerType": "Video"
    },
    {
        "providerCode": "thecontentcallout",
        "providerId": 60816,
        "providerName": "B2B Content Marketing: The Content Callout Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thecxcast",
        "providerId": 60820,
        "providerName": "The CX Cast庐",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thejefffenstershow",
        "providerId": 61476,
        "providerName": "The Jeff Fenster Show",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thelinuxchannel",
        "providerId": 61284,
        "providerName": "The Linux Channel",
        "providerType": "Video"
    },
    {
        "providerCode": "thelonggame",
        "providerId": 60812,
        "providerName": "The Long Game",
        "providerType": "Podcast"
    },
    {
        "providerCode": "themoderncustomer",
        "providerId": 60819,
        "providerName": "The Modern Customer Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thenewwaywework",
        "providerId": 61506,
        "providerName": "The New Way We Work",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thesidehustleshow",
        "providerId": 61495,
        "providerName": "The Side Hustle Show",
        "providerType": "Podcast"
    },
    {
        "providerCode": "thesmartpassiveincomeonlinebusiness",
        "providerId": 61485,
        "providerName": "The Smart Passive Income Podcast",
        "providerType": "Podcast"
    },
    {
        "providerCode": "uwaterloo",
        "providerId": 61018,
        "providerName": "uwaterloo",
        "providerType": "Video"
    },
    {
        "providerCode": "vipresearchgroup",
        "providerId": 61277,
        "providerName": "VIP Research Group",
        "providerType": "Video"
    },
    {
        "providerCode": "womenofimpact",
        "providerId": 61516,
        "providerName": "Women of Impact",
        "providerType": "Podcast"
    },
    {
        "providerCode": "workcheck",
        "providerId": 61504,
        "providerName": "Work Check",
        "providerType": "Podcast"
    },
    {
        "providerCode": "worldchangingideas",
        "providerId": 61497,
        "providerName": "World Changing Ideas",
        "providerType": "Podcast"
    }
]';


INSERT INTO Constants_Artifact_Providers(provider_Id, Provider_Code, Provider_Name, Provider_Type )
SELECT 
    p.providerId,
    p.providerCode,
    p.providerName,
    p.providerType
FROM OPENJSON(@newProviders)
WITH (
    providerId INT '$.providerId',
    providerCode NVARCHAR(MAX) '$.providerCode',
    providerName NVARCHAR(MAX) '$.providerName',
    providerType NVARCHAR(MAX) '$.providerType'
) p 
LEFT JOIN Constants_Artifact_Providers cp 
    ON cp.Provider_Code = p.providerCode AND cp.Provider_Type = p.providerType
WHERE cp.Provider_Id IS NULL

GO

