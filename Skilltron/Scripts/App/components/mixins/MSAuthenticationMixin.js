import * as msal from "@azure/msal-browser";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.MSAuthenticationMixin = {
    msalConfig: {
        auth: {
            navigateToLoginRequestUrl: true, // If "true", will navigate back to the original request location before processing the auth code response.
          },
          cache: {
            cacheLocation: "sessionStorage", // Configures cache location. "sessionStorage" is more secure, but "localStorage" gives you SSO.
          }
    },
    msalInstance : null,
    initializeMsAuthenticator: function()
    {
        var me = this;
        var msalConfig = this.msalConfig;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var delegatedMSTeamPartner = allMoocPartners.find(function (partner) {
                return partner.partnerId === Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
            }, me);
            if(delegatedMSTeamPartner)
            {
                var partnerMetaData = JSON.parse(delegatedMSTeamPartner.partnerMeta);
                msalConfig.auth.clientId = partnerMetaData.clientId;
                msalConfig.auth.redirectUri = partnerMetaData.redirectUri;
                msalConfig.auth.scopes = ["OnlineMeetings.ReadWrite"];
                msalConfig.auth.forceRefresh = true;
                msalConfig.auth.authority = "https://login.microsoftonline.com/{0}".format(partnerMetaData.tenantId);
                me.msalInstance = new msal.PublicClientApplication(msalConfig);
            }
        });        
    },

    authenticateMS: function () {
        Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("appContainer.authentication") });
        var currentAccount = this.msalInstance.getAllAccounts()[0];
        var me = this;
        if (currentAccount) {
            var silentRequest = {
                account: currentAccount,
                forceRefresh: true,
                scopes :["OnlineMeetingArtifact.Read.All", "OnlineMeetings.ReadWrite"]
            };

            this.msalInstance.acquireTokenSilent(silentRequest).then(response => {
                             me.handleRefreshToken(response)}).catch(function (error) {
                Skilltron.app.AppHelper.hideLoadingMask();
                // fallback to interaction when silent call fails
                return me.msalInstance.acquireTokenPopup({}).then(response => {
                             me.handleRefreshToken(response)}).catch(error => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.handleError(error);
                });
            });
        } else {
            try {
                me.msalInstance.acquireTokenPopup({
                    scopes: ["OnlineMeetingArtifact.Read.All", "OnlineMeetings.ReadWrite"]
                }).then(response => {
                    me.handleRefreshToken(response)}).catch(error => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.handleError(error);
                });
            } catch (err) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.handleError(error);
            }
        }
    }
}