Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.HorizontalScroller=React.createClass({
    propTypes:{
        ctrCls:React.PropTypes.string,
        isLoading:React.PropTypes.bool,
        callBackOnMore:React.PropTypes.func,//Function that will be called at the end of right scroll to implement server side pagination

    },
    getDefaultProps:function() {
        return {
            ctrCls:"",
            isLoading:false,
        }
    },

    getInitialState:function(){     
        return {
            isScrollStart:true,
            isScrollEnd:false
        }
    },
    componentDidMount:function(){
        this.setState({});
    },

    render:function(){
        return (
            <div className={"horizontal-scroller {0}".format(this.props.ctrCls)}>
                {this.showLoadPrevButton()}
                <Scrollbars ref="scrollbars" id="horizontal-scroller-scrollbars" autoHide onScrollFrame={this.handleScroll}>
                    {this.props.children}
                </Scrollbars>
                {this.canShowLoadMore() ? this.showLoadMoreButton() : ""}
            </div>
        );
    },

    handleScroll:function(scrollObject){
        var leftScroll=scrollObject.left;
        var isRechedEndScroll = Skilltron.app.AppHelper.isRtl() ? leftScroll === -1 : leftScroll >= 1;
        if(leftScroll===0){
            this.setState({
                isScrollStart:true
            });
        }else{
            if(this.state.isScrollStart){
                this.setState({
                    isScrollStart:false
                });
            }
        }
        if(isRechedEndScroll){
            this.setState({
                isScrollEnd:true
            },function(){
                if(typeof this.props.callBackOnMore==="function"){
                    this.props.callBackOnMore();
                }
            });
        }else{
            if(this.state.isScrollEnd){
                this.setState({
                    isScrollEnd:false
                });
            }
        }
    },
    canShowLoadMore:function(){
        var scrollbars=this.refs.scrollbars;
        if(scrollbars){
            var values=scrollbars.getValues();
            if(values.clientWidth!==values.scrollWidth){
                return true;
            }
        }
        return false;

    },
    showLoadMoreButton: function () {
        return  this.state.isScrollEnd ? "" : (
            <AppButton buttonCls="scroll-nav-btn load-more-btn" buttonLabel=""
                       buttonIconCls="icon-next-resp"
                       clickHandler={this.showMore}
                       isNewIcon={true}
                       />);
    },

    showLoadPrevButton: function () {
        return  this.state.isScrollStart ? "" :
            (<AppButton buttonCls="scroll-nav-btn load-prev-btn" buttonLabel=""
                        buttonIconCls="icon-next-resp"
                        clickHandler={this.showPrev}
                        isNewIcon={true}
                        />);
    },

    showPrev:function(){
        var element = ReactDOM.findDOMNode(this.refs.scrollbars),
        scrollLeft = $(element).children(":first").scrollLeft();
        var clientWidth=this.refs.scrollbars.getClientWidth();
        var scrollWidth = Skilltron.app.AppHelper.isRtl() ? scrollLeft + (clientWidth) : scrollLeft - (clientWidth);
        $(element).children(":first").animate({
            scrollLeft: scrollWidth
        }, 300);
    },
    showMore:function(){
        var element = ReactDOM.findDOMNode(this.refs.scrollbars),
        scrollLeft=$(element).children(":first").scrollLeft();
        var clientWidth=this.refs.scrollbars.getClientWidth();
        if (!this.props.isLoading) {
            var scrollWidth = Skilltron.app.AppHelper.isRtl() ? scrollLeft - (clientWidth) : scrollLeft + (clientWidth);
            $(element).children(":first").animate({
                scrollLeft: scrollWidth
            }, 300);
        }
       
    },
    resetScrollPosition:function(){
        this.refs.scrollbars.scrollToLeft();
    }
});