Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ScalarDisplay = React.createClass({
    propTypes: {
        caption: React.PropTypes.string,
        clsName: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        isLinear: React.PropTypes.bool,
        displayValue: React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isLinear: false,
            caption : ""
        };
    },

    render: function () {
        var toRender;

        if (this.props.isLinear) {
            toRender = (
                <div className={"scalar-display linear " + this.props.ctrCls}>
                    <span className="show-loading-placeholder"><AppIcon ctrCls="scalar-display-icon" iconCls={this.props.clsName} /></span>
                    <span className="scalar-display-value"><span className="show-loading-placeholder">{this.props.displayValue}</span></span>
                    <span className="scalar-display-caption"><span className="show-loading-placeholder">{this.props.caption}</span></span>
                </div>
            );
        } else {
            toRender = (
                <div className={"scalar-display non-linear " + this.props.ctrCls}>
                    <span className="scalar-display-caption">{this.props.caption.toUpperCase()}</span>
                    <div className="icon-and-value">
                        <AppIcon ctrCls="scalar-display-icon" iconCls={this.props.clsName} />
                        <span className="scalar-display-value">{this.props.displayValue}</span>
                    </div>
                </div>
            );
        }

        return toRender;
    }

});
