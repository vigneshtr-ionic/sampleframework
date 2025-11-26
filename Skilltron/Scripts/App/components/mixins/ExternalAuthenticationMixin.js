
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ExternalAuthenticationMixin = {
    mixins:[SkilltronUI.mixin.MSAuthenticationMixin,SkilltronUI.mixin.GMeetAuthenticationMixin],

    componentDidMount: function()
    {
        this.initializeAuthenticators();
    },

    initializeAuthenticators () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            if (allMoocPartners.length > 0) {
                var gMeetProvider = allMoocPartners.find(function (partner) {
                    return partner.partnerId === Skilltron.model.MOOCPartners.Partners.GMEET;
                });
                var msTeamsProvider = allMoocPartners.find(function (partner) {
                    return partner.partnerId === Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
                });
                if (gMeetProvider) {
                    me.initializeGmeetAuthenticator();
                }else if(msTeamsProvider)
                {
                    me.initializeMsAuthenticator();
                }
            }
        });
    },

    isExternalAuthenticationRequired: function(batchData)
    {
        return (batchData.isMsAuthNeeded() || batchData.isGMeetAuthNeeded());
    },

    authenticateProvider: function(batchData, isMSTeamD = false)
    {
        if(isMSTeamD || batchData?.isMsAuthNeeded())
        {
            this.authenticateMS();
        }
        else if(batchData?.isGMeetAuthNeeded())
        {
            this.authenticateGmeet();
        }
    }
}