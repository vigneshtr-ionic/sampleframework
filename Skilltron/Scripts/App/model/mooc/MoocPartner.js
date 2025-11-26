Utils.namespace("Skilltron.model");

Skilltron.model.MoocPartner = (function () {
    const MoocPartnerClass = function (config) {
        config = config || {};
        this.partnerId = config.partnerId || 0;
        this.partnerName = config.partnerName || "";
        this.partnerMeta = config.partnerMeta ? JSON.parse(config.partnerMeta) : null;
    };

    Utils.extend(MoocPartnerClass.prototype, {

        //This property is used to enable MOOC Module option for Hosted Modules
        considerAsMoocModule: function() {
            return !!this.partnerMeta?.considerAsMoocModule;
        },

        isMoocPartner: function() {
            return (this.partnerId > 0 && this.partnerId < 100);
        },
    })

    return MoocPartnerClass;
})();

module.exports = Skilltron.model.MoocPartner;
