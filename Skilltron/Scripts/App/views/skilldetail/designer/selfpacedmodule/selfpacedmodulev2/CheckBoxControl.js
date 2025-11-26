Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

SkilltronUI.view.skilldetail.designer.CheckBoxControl = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        checkBoxLabel: React.PropTypes.any,
        value: React.PropTypes.number,
        isChecked: React.PropTypes.bool,
        clickHandler: React.PropTypes.func
    },

    render: function () {
        var activeCls = (this.props.isChecked) ? "active" : "";
        return <div className={"checkbox-row {0}".format(this.props.ctrCls)} onClick={this.onCheck}>
            <div className={"checkbox-btn {0}".format(activeCls)}>
                <div className={"checkbox-highlight"}/>
            </div>
            <div className={"setting-text"}>
                {this.props.checkBoxLabel}
            </div>
        </div>;
    },

    onCheck: function (e) {
        e.stopPropagation();
        this.props.clickHandler(this.props.value);
    }
});