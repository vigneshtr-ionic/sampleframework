Utils.namespace("Skilltron.model");

Skilltron.model.LearningWalletConfiguration = (function () {
    var LearningWalletConfigurationClass = function (learningWalletConfiguration) {
        learningWalletConfiguration = learningWalletConfiguration || {};
        this.enabled = learningWalletConfiguration.enabled;
        this.currencyConfiguration = learningWalletConfiguration.currencyConfiguration || "";
        this.routeConfig = learningWalletConfiguration.routeConfig || "";
        this.currencyName = learningWalletConfiguration.currencyName || "";
        this.currencySymbol = learningWalletConfiguration.currencySymbol || "";
        this.currencyImage = learningWalletConfiguration.currencyImage || "";
        this.selfRechargeAllowed = learningWalletConfiguration.selfRechargeAllowed || false;
        this.maxModuleprice = learningWalletConfiguration.maxModuleprice || 0;

        // routes
        this.baseUrl = learningWalletConfiguration.baseUrl || "";
        this.budgetUrl = learningWalletConfiguration.budgetUrl || "";
        this.pricingUrl = learningWalletConfiguration.pricingUrl || "";
        this.analyticsUrl = learningWalletConfiguration.analyticsUrl || "";
        this.init();
    };

    Utils.extend(LearningWalletConfigurationClass.prototype, {
        init: function () {
            var currencyConfiguration = this.currencyConfiguration;
            if (currencyConfiguration) {
                this.currencyName = currencyConfiguration.currencyName;
                this.currencySymbol = currencyConfiguration.currencySymbol;
                this.currencyImage = currencyConfiguration.currencyImage;
            }
            if (this.routeConfig) {
                var routeConfigObject = this.routeConfig;
                this.baseUrl = routeConfigObject.baseUrl;
                this.budgetUrl = routeConfigObject.budgetUrl;
                this.pricingUrl = routeConfigObject.pricingUrl;
                this.analyticsUrl = routeConfigObject.analyticsUrl;
            }
        },

        getCurrencySymbol: function () {
            return this.currencySymbol;
        },

        getCurrencyName: function () {
            return this.currencyName;
        },

        getCurrencyImage: function () {
            return this.currencyImage;
        },

        getBaseURL: function () {
            return this.baseUrl;
        },

        isLearningWalletEnabled: function () {
            return (typeof this.enabled !== "undefined" && this.enabled === true);
        },

        isBudgetUrlDefined: function () {
            return this.budgetUrl !== "";
        },

        isPricingUrlDefined: function () {
           return this.pricingUrl !== "";
        },

        isAnalyticsUrlDefined: function () {
            return this.analyticsUrl !== "";
        },
    });
    return LearningWalletConfigurationClass;
})();

module.exports = Skilltron.model.LearningWalletConfiguration;