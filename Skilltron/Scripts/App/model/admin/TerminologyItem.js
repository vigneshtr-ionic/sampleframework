Utils.namespace("Skilltron.model.admin");

Skilltron.model.admin.TerminologyItem = (function () {
    var TerminologyItemClass = function (config) {
        config = config || {};

        this.itemIdentifier = config.itemIdentifier || "";
        this.itemName = config.itemName || "";
        this.singularForm = config.singularForm || "";
        this.pluralForm = config.pluralForm || "";
        this.examples = config.examples || [];
    };

    Utils.extend(TerminologyItemClass.prototype, {
        setSingularForm: function (singularForm) {
            this.singularForm = singularForm;
        },

        setPluralForm: function (pluralForm) {
            this.pluralForm = pluralForm;
        }
    });

    return TerminologyItemClass;
})();

module.exports = Skilltron.model.admin.TerminologyItem;
