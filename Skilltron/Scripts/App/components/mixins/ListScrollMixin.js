/**
 * Created by ragu on 14-02-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ListScrollMixin = {

    componentDidMount: function () {
        this.checkMethods();
    },

    componentDidUpdate: function () {
        this.checkMethods();
        if (typeof this.props.stateId !== 'undefined') {
            var scrollValue = Skilltron.app.AppHelper.getUIState(this.props.stateId);
            this.setScrollTop(scrollValue.y);
        }
        else
            throw "There is no stateId defined";
    },

    componentWillUnmount: function () {
        this.checkMethods();
        this.getScrollTop();
    },

    checkMethods: function () {
        if (!Utils.isFunction(this.getScrollTop)) {
            throw "Consumer should implement getScrollTop()";
        } else if (!Utils.isFunction(this.setScrollTop)) {
            throw "Consumer should implement setScrollTop()";
        }
        return true;
    }

};