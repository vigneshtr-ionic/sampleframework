Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.WidgetScrollMixin = {

    getInitialState: function () {
        return {
            rowNumber: 1
        };
    },
    
    showLoadMoreButton: function (ctrCls,list,containerId) {
        var allItemsShown = this.state.itemCountPerRow * this.state.rowNumber >= list.length;
        return this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY || allItemsShown ? "" : (
            <AppButton buttonCls={ctrCls} buttonLabel=""
                       buttonIconCls="icon-right-arrow"
                       clickHandler={this.showMore.bind(null,list,containerId,SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE)}/>);
    },

    showLoadPrevButton: function (ctrCls,containerId) {
        return this.state.rowNumber === 1 ? "" :
            (<AppButton buttonCls={ctrCls} buttonLabel=""
                        buttonIconCls="icon-right-arrow"
                        clickHandler={this.showPrev.bind(null,containerId)}/>);
    },

    showMore: function (list,containerId) {
        var allItemsShown = this.state.itemCountPerRow * this.state.rowNumber >= list.length;
        var element = $("#{0}".format(containerId))["0"];


        if (allItemsShown) {
            if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
                $("#{0}".format(containerId)).children(":first").animate({
                    scrollLeft: "+=" + element.clientWidth
                }, 500);
            }
        } else {
            this.setState({
                rowNumber: this.state.rowNumber + 1
            }, function () {
                if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
                    var scrollWidth = this.refs.scrollbars.getScrollWidth();
                    $("#{0}".format(containerId)).children(":first").animate({
                        scrollLeft: scrollWidth
                    }, 500);
                }
            });
        }
    },

    showPrev: function (containerId) {
        this.setState({
            rowNumber: this.state.rowNumber - 1
        },function() {
            var element = $("#{0}".format(containerId))["0"],
                scrollLeft = $("#{0}".format(containerId)).children(":first").scrollLeft();
            $("#{0}".format(containerId)).children(":first").animate({
                scrollLeft: scrollLeft - (element.clientWidth)
            }, 500);
        });
    }
}