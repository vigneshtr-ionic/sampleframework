Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.DataFetchAndDisplayMixin = {
    getInitialState: function() {
        return {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        };
    },

    render: function () {
        this.checkAndProceed();

        var toRender;
        switch (this.state.loadingState) {
            case SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING:
                toRender = this.showFetchingMessage();
                break;
            case SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY:
                toRender = this.showEmptyData();
                break;
            case SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE:
                toRender = this.showData();
                break;
            case SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.OFFLINE_NOT_AVAILABLE:
                if (!Utils.isFunction(this.showOfflineNotAvailableMessage)) {
                    throw "Consumer should implement showOfflineNotAvailableMessage() for Offline Access";
                }
                toRender = this.showOfflineNotAvailableMessage();
                break;
            default:
                toRender = null;
        }
        return toRender;
    },

    checkAndProceed: function() {
        if (!Utils.isFunction(this.showFetchingMessage)) {
            throw "Consumer should implement showFetchingMessage()";
        } else if (!Utils.isFunction(this.showEmptyData)) {
            throw "Consumer should implement showEmptyData()";
        } else if (!Utils.isFunction(this.showData)) {
            throw "Consumer should implement showData()";
        }
        return true;
    },

    // Utility method to display a centered message on the UI
    getCenteredMessageDisplay: function (ctrCls, message, showSpinner) {
        // TODO: Implementation of spinner can be improved
        return (
            <div className={ctrCls || ""}>
                <div className="text-center center-message">
                    { showSpinner ? <div className="loading-spinner"/> : "" }
                    { showSpinner ? <br/> : "" }
                    { message }
                </div>
            </div>);
    },

    DataLoadingStates: {
        FETCHING: 0,
        FETCHED_BUT_EMPTY: 1,
        FETCHED_AND_AVAILABLE: 2,
        OFFLINE_NOT_AVAILABLE: 3
    }
};

