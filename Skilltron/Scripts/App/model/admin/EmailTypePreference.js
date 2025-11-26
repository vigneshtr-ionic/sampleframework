/**
 * Created by ragu on 08-08-2016.
 */
Utils.namespace("Skilltron.model");

Skilltron.model.EmailTypePreference = (function () {
    var emailTypePreferenceClass = function (preferencedata) {
        preferencedata = preferencedata || {};
        this.emailTypeId = preferencedata.emailTypeId || 0;
        this.emailTypeDescription = preferencedata.emailTypeDescription || "";
        this.isEnabled = preferencedata.isEnabled;
        this.isCustomized = preferencedata.isCustomized || false;
        this.templateFilePath = preferencedata.templateFilePath || "";
        this.emailPlaceHolders = preferencedata.emailPlaceHolders || "";
        this.emailSubject = preferencedata.emailSubject || "";
        this.emailHeaderText = preferencedata.emailHeaderText || "";
        this.emailFooterText = preferencedata.emailFooterText || "";
        this.emailFooterImageUrl = preferencedata.emailFooterImageUrl || "";
        this.configurationMetaData = typeof preferencedata.configurationMetaData==="string" ? JSON.parse(preferencedata.configurationMetaData) : preferencedata.configurationMetaData || {};
    };

    Utils.extend(emailTypePreferenceClass.prototype, {
        setEmailTypeId: function (emailTypeId) {
            this.emailTypeId = emailTypeId;
        },

        setEmailTypeDescription: function (emailTypeDescription) {
            this.emailTypeDescription = emailTypeDescription;
        },

        setIsEnabled: function (isEnabled) {
            this.isEnabled = isEnabled;
        },
        setIscustomized:function(isCustomized)
        {
            this.isCustomized=isCustomized;
        },

        setConfigurationMetaData:function(configurationMetaData){
            this.configurationMetaData=configurationMetaData;
        },

        getEmailTypeCategory: function () {
            return this.configurationMetaData.category || "";
        },

        getEmailTypeCategoryOrder: function () {
            return this.configurationMetaData.categoryOrder || 1;
        }
    });

    return emailTypePreferenceClass;
})();

module.exports = Skilltron.model.EmailTypePreference;