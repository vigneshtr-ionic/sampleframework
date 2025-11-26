Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AddYourFirst = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        typeName: React.PropTypes.string,
        onAdd: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onAdd: Utils.emptyFn
        };
    },

    render: function () {
        var addYourFirst = S.getLocaleText("common.addYourFirst");

        return (
            <div className={this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar"}>
                <div className="text-center center-message add-your-first">
                    <div className="caption">{S.getLocaleText("widgets.addYourFirst.caption").format(this.props.typeName)}...</div>
                    <AppButton buttonCls="add-first-button" clickHandler={this.props.onAdd}>
                        <AppIcon iconCls="add-first-icon" notSvg={true}/>
                    </AppButton>
                    <div className="bottom-caption">{addYourFirst}</div>
                </div>
            </div>
        );
    }
});

