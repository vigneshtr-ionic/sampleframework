Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

// React Utility class for a Required Input Field, used in conjunction within DIV with class "data-input-form"
SkilltronUI.util.RequiredField = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        invalidMessage: React.PropTypes.string,
        labelItem: React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            invalidMessage: "",
            labelItem: ""
        };
    },

    render: function () {
        var invalidMessageDisplay = "", renderLabelItem = "";
        if (this.props.labelItem) {
            renderLabelItem = (
                <div className="input-label-item inline-block">
                    {this.props.labelItem}
                </div>
            )
        }
        if (this.props.invalidMessage) {
            invalidMessageDisplay = <div className="invalid-message">{this.props.invalidMessage}</div>;
        }

        return (
            <div className={"required-field " + (this.props.ctrCls)}>
                {renderLabelItem}
                <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/>
                {this.props.children}
                {invalidMessageDisplay}
            </div>
        );
    }
});

