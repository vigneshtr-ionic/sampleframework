Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.GMeetAuthenticationMixin = {
    apiConfig: {},
    tokenClient: null,
    gmeetInitPromise: null,

    initializeGmeetAuthenticator: function () {
        var me = this;        
        this.gmeetInitPromise = Skilltron.app.StaticDataHelper.getMOOCPartners()
            .then(function (allMoocPartners) {
                var moocPartners = allMoocPartners.filter(function (partner) {
                    return me.props.moduleData?.isPartnerApplicableForModule(partner.partnerId);
                });

                var gMeetProvider = moocPartners.find(function (partner) {
                    return partner.partnerId === Skilltron.model.MOOCPartners.Partners.GMEET;
                });

                if (gMeetProvider) {
                    var partnerMetaData = JSON.parse(gMeetProvider.partnerMeta);
                    me.apiConfig.apiKey = partnerMetaData.apiKey;
                    me.apiConfig.clientId = partnerMetaData.clientId;
                    me.apiConfig.scope = "https://www.googleapis.com/auth/calendar";

                    return new Promise(function (resolve) {
                        gapi.load('client', function () {
                            me.initClient().then(resolve);
                        });
                    });
                } else {
                    return Promise.reject("No GMeet provider found");
                }
            });

        return this.gmeetInitPromise;
    },

    initClient: function () {
        var me = this;
        return gapi.client.init({
            apiKey: this.apiConfig.apiKey,
            discoveryDocs: ["https://www.googleapis.com/discovery/v1/apis/calendar/v3/rest"],
        }).then(function () {
            me.tokenClient = google.accounts.oauth2.initTokenClient({
                client_id: me.apiConfig.clientId,
                scope: me.apiConfig.scope,
                callback: function (tokenResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    Skilltron.app.GMeetSessionHelper.setToken(tokenResponse);
                    
                    me.handleRefreshToken({
                        accessToken: tokenResponse.access_token
                    });
                },
            });
        });
    },
    
    authenticateGmeet: function () {
       
        if (Skilltron.app.GMeetSessionHelper.isSignedIn()) {
            Skilltron.app.AppHelper.hideLoadingMask();
            this.handleRefreshToken({ accessToken: Skilltron.app.GMeetSessionHelper.getAccessToken() });
        }
        else {
            var me = this;
            var ready = this.gmeetInitPromise || Promise.resolve();
            ready.then(function () {
                if (!me.tokenClient) {
                    console.error("Token client not initialized");
                    return;
                }
                Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("appContainer.authentication") });
                me.tokenClient.requestAccessToken({ prompt: '' });
            }).catch(function (err) {
                console.error("GMeet init failed:", err);
            });
        }
        
    }
};
