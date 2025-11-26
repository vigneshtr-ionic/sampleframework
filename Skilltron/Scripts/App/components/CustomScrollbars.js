var Scrollbars=require("react-custom-scrollbars").default;
var CustomScrollbars=React.createClass({
    componentDidMount:function(){
        var scrollbarRef=this.refs._scrollbars;
        this.scrollTop=scrollbarRef.scrollTop;
        this.scrollLeft=scrollbarRef.scrollLeft;
        this.scrollToTop=scrollbarRef.scrollToTop;
        this.scrollToBottom=scrollbarRef.scrollToBottom;
        this.scrollToLeft=scrollbarRef.scrollToLeft;
        this.scrollToRight=scrollbarRef.scrollToRight;
        this.getScrollLeft=scrollbarRef.getScrollLeft;
        this.getScrollTop=scrollbarRef.getScrollTop;
        this.getScrollWidth=scrollbarRef.getScrollWidth;
        this.getScrollHeight=scrollbarRef.getScrollHeight;
        this.getClientWidth=scrollbarRef.getClientWidth;
        this.getClientHeight=scrollbarRef.getClientHeight;
        this.getValues=scrollbarRef.getValues;

    },
    render:function(){
        var isRenderingMainScrollbar = this.props.isRenderingMainScrollbar;
        return (
        <Scrollbars
            {...this.props}
            ref={"_scrollbars"}
            renderThumbHorizontal={this.renderThumbHorizontal}
            renderThumbVertical={this.renderThumbVertical}
            renderTrackHorizontal={this.renderTrackHorizontal}
            renderTrackVertical={this.renderTrackVertical}
            renderView={isRenderingMainScrollbar ? this.renderMainScrollbarView : this.renderView}
        >
            {this.props.children}
        </Scrollbars>
        );
            
    },
    renderTrackVertical:function(props){
        return <div {...props} className="scrollbar-track track-vertical"/>
    },
    renderTrackHorizontal:function(props){
        return <div {...props} className="scrollbar-track track-horizontal"/>
    },
    renderThumbHorizontal:function(props){
        var isScrollbarVisible = (typeof this.getScrollWidth === "function") && (typeof this.getClientWidth === "function") && this.getScrollWidth() !== this.getClientWidth();
        return (
            <div {...props} className={"scrollbar-thumb thumb-horizontal {0}".format(isScrollbarVisible ? "show-border" : "")} />
        );
    },
    renderThumbVertical:function(props){
        var isScrollbarVisible = (typeof this.getScrollHeight === "function") && (typeof this.getClientHeight === "function") && this.getScrollHeight() !== this.getClientHeight();
        return (
            <div {...props} className={"scrollbar-thumb thumb-vertical {0}".format(isScrollbarVisible ? "show-border" : "")} />
        );
    },
    renderView: function(props){
        return <div {...props} className={Skilltron.app.AppHelper.isRtl() ? "rtl-scrollbar" : ""}/>
    },
    renderMainScrollbarView: function(props){
        return <div {...props}  id={"main-scrollbar"} className={"main-scrollbar-container {0}".format(Skilltron.app.AppHelper.isRtl() ? "rtl-scrollbar" : "")} /> // main-scrollbar-container This class is used for Automation purpose
    }
});

module.exports=CustomScrollbars;