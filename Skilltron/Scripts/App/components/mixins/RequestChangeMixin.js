Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

// Alternative to the React's deprecated LinkedStateMixin
SkilltronUI.mixin.RequestChangeMixin = {
    requestChange: function (stateVariable, associatedReactComponentRef) {
        var me = this;
        return function (e) {
            var cpt;
            if (associatedReactComponentRef) {
                cpt = me.refs[associatedReactComponentRef];
                if (cpt && typeof cpt.getValue !== "function") {
                    var displayName = cpt.constructor ? cpt.constructor.displayName : cpt;
                    throw "React Component " + displayName + " does not implement getValue()";
                }
            }

            var newValue = cpt ? cpt.getValue() : e.currentTarget.value;
            var newState = {};
            newState[stateVariable] = newValue;
            me.setState(newState);
            if(me.trackUserStateUpdate){
                me.trackUserStateUpdate(stateVariable,newValue)
            }
        };
    }
};
