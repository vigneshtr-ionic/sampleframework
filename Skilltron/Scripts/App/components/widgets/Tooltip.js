Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.Tooltip = React.createClass({
    propTypes: {
        message: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        position: React.PropTypes.string, //Skilltron.model.PositionTypes
        rawHtml: React.PropTypes.element,
        hideTooltip: React.PropTypes.bool,
        withoutWrapper: React.PropTypes.bool,
        showTooltip: React.PropTypes.bool,
        dynamicPosition: React.PropTypes.bool,
        style: React.PropTypes.object
    },

    getDefaultProps: function(){
        return {
            message: '',
            ctrCls: '',
            position: Skilltron.model.PositionTypes.RIGHT,
            rawHtml: null,
            hideTooltip: false,
            withoutWrapper: false,
            containerStyles:{},
            showTooltip: false,
            dynamicPosition: false,
            style: {}
        };
    },

    getInitialState: function(){
        this.tooltipRef = null;
        return {
            isShown: false,
            tooltipPosition: null
        }
    },

    getTooltipPosition () {
        let position = null;
        let containerRef = this.props.containerRef;
        if (containerRef && this.tooltipRef) {
            // Get container top and bottom position
            const {
                top: containerTop,
                bottom: containerBottom
            } = containerRef?.getBoundingClientRect() || {};

            // Get tooltip top and bottom position
            const {
                top: tooltipTop,
                bottom: tooltipBottom
            } = this.tooltipRef.getBoundingClientRect() || {};

            if ((tooltipBottom > containerBottom) || (tooltipTop - containerTop > containerBottom - tooltipBottom)) {
                // Tooltip would go below the popup, so place it above the trigger
                // Tooltip would go above the popup and there's more space above, so place it above the trigger
                position = Skilltron.model.PositionTypes.TOP;
            } else {
                // Tooltip would fit below the popup, so place it below the trigger
                position = Skilltron.model.PositionTypes.BOTTOM;
            }
        }
        return position;
    },

    showTooltip: function(){
        const position = this.props.dynamicPosition ? this.getTooltipPosition() : null;
        this.setState({
            isShown: true,
            tooltipPosition: position
        });
    },

    hideTooltip: function(){
        this.setState({
            isShown: false
        });
    },

    getTooltipMessage () {
        const shouldShowTooltip = this.state.isShown || this.props.showTooltip;
        let tooltip = null;
        if (shouldShowTooltip) {
            tooltip = (
                <div
                    key={"tooltip"}
                    className={"tooltip-bubble tooltip-position-{0}".format(this.state.tooltipPosition || this.props.position)}
                    style={{"left" : this.props?.containerStyles?.containerAllignment}}
                    ref={(e) => e && e.style.setProperty('--arrowAllignment',this.props?.containerStyles?.arrowAllignment)}
                >
                    <div className="tooltip-message">
                        { this.props.message ? this.props.message : this.props.rawHtml }
                    </div>
                </div>
            )
        }
        return tooltip;
    },

    render: function(){
        if (this.props.hideTooltip) {
            return this.props.children;
        } else {
            const tooltipContainerCls = " tooltip-content-wrapper {0}".format(this.props.ctrCls);
            const tooltip = this.getTooltipMessage();
            if (this.props.withoutWrapper) {
                const newProps = {
                    className : this.props.children.props.className + tooltipContainerCls,
                    onMouseEnter : this.showTooltip,
                    onMouseLeave : this.hideTooltip
                };
                return React.cloneElement(this.props.children, newProps, tooltip, ...this.props.children.props.children);
            } else {
                return (
                    <div
                        className={tooltipContainerCls}
                        onMouseEnter={this.showTooltip}
                        onMouseLeave={this.hideTooltip}
                        ref={ref => this.tooltipRef = ref}
                        style={this.props.style}
                    >
                        {tooltip}
                        {this.props.children}
                    </div>
                );
            }
        }
    }
});