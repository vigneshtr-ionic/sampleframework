/**
 * Created by ragu on 14-02-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.UIStateMixin = {
    _isUIReady:false,

    componentDidMount: function () {
        this.checkMethods();
    },

    componentDidUpdate: function () {
        this.checkMethods();
        if (typeof this.props.uiStateId !== 'undefined' && !this._isUIReady) {
            var scrollValue = Skilltron.app.AppHelper.getUIState(this.props.uiStateId);
            this.setScrollState(scrollValue);
            this._isUIReady = true;
        }
    },

    resetUIStateFlag: function () {
        this._isUIReady = false;
    },

    componentWillUnmount: function () {
        this.checkMethods();
        this.getScrollState();
        this._isUIReady = false;
    },

    checkMethods: function () {
        if (!Utils.isFunction(this.getScrollState)) {
            throw "Consumer should implement getScrollState()";
        } else if (!Utils.isFunction(this.setScrollState)) {
            throw "Consumer should implement setScrollState()";
        }
        return true;
    }

};