Utils.namespace("Skilltron.model.interactive");

Skilltron.model.interactive.InteractiveActivity = (function (parentClass) {

    var InteractiveActivityClass = function (config) {
        config = config || {};
        this.isScrom = config.isScrom || false;
        this.isXAPI = config.isXAPI || false;
        this.isAnimatedPpt = config.isAnimatedPpt || false;
        this.lrsConfig = config.lrsConfig || {};
        this.activityMetaInformation = config.activityMetaInformation || "";
        this.activityType = Skilltron.model.Activity.ActivityTypes.INTERACTIVE
        parentClass.call(this, config);
    };

    Utils.extendClass(parentClass, InteractiveActivityClass);

    Utils.extend(InteractiveActivityClass.prototype, {
    
        opensInNewTab: function() {
            var isOpenIntractiveInNewTab =  this.activityMetaInformation.length > 0 && JSON.parse(this.activityMetaInformation).opensInNewTab ?
                                        JSON.parse(this.activityMetaInformation).opensInNewTab: false;
            return isOpenIntractiveInNewTab;
        }
    });

    return InteractiveActivityClass;

})(Skilltron.model.document.DocumentActivity);

module.exports = Skilltron.model.interactive.InteractiveActivity;
