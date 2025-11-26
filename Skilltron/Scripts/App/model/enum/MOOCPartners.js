Utils.namespace("Skilltron.model");

Skilltron.model.MOOCPartners = {
    Partners: {
        UDEMY: 1,
        HMM: 2,
        CULTUREWIZARD: 3,
        BIGTHINK: 4,
        ROSETTASTONE: 5,
        GAMELEARN: 6,
        COURSERA: 7,
        EDX: 8,
        GETABSTRACT: 9,
        DITTOLMS: 10,
        ALCHEMY: 12,
        GO1: 13,
        FOUNTAINHEAD: 14,
        LINKEDINLEARNING: 15,
        PERCIPIO: 16,
        MENTORA: 17,
        BUSUU: 18,
        COUNTRYNAVIGATOR: 19,
        PLURALSIGHT: 20,
        ECORNELL: 21,
        SUCCESSFACTORS: 22,
        SMARTMONEY: 23,
        PPM: 24,
        GOODHABITZ: 25,
        SPEAKIN : 26,
        MINDTICKLE : 27,
        LIBRARYWALA : 28,
        HARAPPA : 29,
        CROSS_KNOWLEDGE : 30,
        METTL : 31,
        SAP_LITMOS : 32,
        AMPLIFAI: 33,
        HBP: 34,
        DATACAMP: 35,
        CLOUDGURU: 36,
        ANALYTICS_VIDHYA: 37,
        DOSELECT: 38,
        HIVE: 39,
        SPARKODE: 40,
        MCKINSEY: 41,
        LEONARDO: 42,
        CREATORECONOMY: 107,
        TANDF: 110,
        MYACADEMYEVENTS: 10001,
        MYACADEMYCOACHING: 10002,
        XOXODAY: 10003,
        DISPRZLTI:3000,
        //Hosted Module Providers
        HOSTED_DISPRZ_ORIGINALS : 4000,
        // Live Providers
        DISPRZ: 50000,
        ZOOM: 50001,
        DISPRZ_LIVE_V2: 50002,
        MS_TEAMS: 50003,
        MS_TEAMS_D: 50004,
        GMEET: 50005
    },

    ProviderNames: {},
    PartnerLogos: {}
};

Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.UDEMY] = "Images/mooclogos/udemy-logo.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.HMM] = "Images/mooclogos/hmm-logo.jpg";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.GAMELEARN] = "Images/mooclogos/gamelearn-logo.jpg";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.BIGTHINK] = "Images/mooclogos/big-think-logo.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.CULTUREWIZARD] = "Images/mooclogos/culture-wizard-logo.jpg";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.ROSETTASTONE] = "Images/mooclogos/rosetta-stone-logo.jpg";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2] = "Images/gameinar-logo.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.MS_TEAMS] = "Images/msteams.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D] = "Images/msteams.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.ZOOM] = "Images/zoom.png";
Skilltron.model.MOOCPartners.PartnerLogos[Skilltron.model.MOOCPartners.Partners.GMEET] = "Images/gmeet.png";

Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.UDEMY] = "Udemy";
Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.HMM] = "HMM";
Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.GAMELEARN] = "Gamelearn";
Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.BIGTHINK] = "Big Think";
Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.CULTUREWIZARD] = "Culture Wizard";
Skilltron.model.MOOCPartners.ProviderNames[Skilltron.model.MOOCPartners.Partners.ROSETTASTONE] = "Rosetta Stone";

module.exports = Skilltron.model.AppViewTypes;
