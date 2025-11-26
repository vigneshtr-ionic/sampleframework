Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ShowMoreWidget = React.createClass({
    propTypes: {
        isExpanded: React.PropTypes.bool,
        itemSize:React.PropTypes.object.isRequired,
        rowsToShow:React.PropTypes.number
    },
    
    getDefaultProps: function(){
        return {
            isExpanded: false,
            rowsToShow:1
        }
    },

    getInitialState: function () {
        return {
            isExpanded: this.props.isExpanded,
            itemsPerRow: 1
        };
    },

    toggleShowMore: function(){
        this.setState({
            isExpanded: !this.state.isExpanded
        });
    },

    componentDidMount: function(){
        this.updateItemsPerRow();
        window.addEventListener('resize', this.handleWindowResize);
    },

    updateItemsPerRow: function(){
        var wrapperEl       = this.refs.contentWrapper,
            wrapperWidth    = wrapperEl.getBoundingClientRect().width,
            // wrapperHeight   = wrapperEl.getBoundingClientRect().height,
            itemWidth       = this.props.itemSize.width,
            // itemHeight      = this.props.itemSize.height,
            itemMargin      = this.props.itemSize.margin,
            totalItemWidth  = itemWidth+itemMargin+20; //adding 20 here will ensure that there is atleast 20px extra space or gap vertically for stacking a new item
            // totalItemHeight = itemHeight+itemMargin+10; //adding 10 here will ensure that there is atleast 10px extra space or gap horizontally for stacking a new item
        
        this.setState({
            itemsPerRow: Math.floor(wrapperWidth / (totalItemWidth))
        });
    },

    handleWindowResize: function(){
        this.updateItemsPerRow();
    },

    componentWillUnmount: function () {
        window.removeEventListener('resize', this.handleWindowResize);
    },

    render: function () {
        var content = this.props.children,
            rowsToShow = this.props.rowsToShow,
            itemsToShow = rowsToShow * this.state.itemsPerRow,
            isShowMoreRequired = Array.isArray(content) && content.length > itemsToShow,
            CustomTag = this.props.tag || 'div';

        if (isShowMoreRequired) {
            content = this.state.isExpanded ? content: content.slice(0, itemsToShow);
        }
        toRender = (
            <div className="show-more-widget-wrapper">
                <CustomTag className={this.props.className} ref="contentWrapper">
                    {content}
                </CustomTag>
                {
                    isShowMoreRequired 
                    ? <AppButton buttonCls="show-more-button" buttonLabel={this.state.isExpanded ? S.getLocaleText("common.showLessText"): S.getLocaleText("common.showAllText")}
                        buttonIconCls="icon-dropdown" clickHandler={this.toggleShowMore}
                        buttonIconCtrCls={this.state.isExpanded ? "rotate180" : ""}/> 
                    : '' 
                }
            </div>
        );

        return toRender;
    }
});
