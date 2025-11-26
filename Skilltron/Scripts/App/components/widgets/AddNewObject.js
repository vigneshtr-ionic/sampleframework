Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AddNewObject = React.createClass({
    propTypes: {
        caption: React.PropTypes.string.isRequired,
        onInvoke: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onInvoke: Utils.emptyFn
        };
    },

    render: function () {
        return (
            <div className="add-your-first text-center">
                <AppButton buttonCls="add-first-button" clickHandler={this.props.onInvoke}>
                    <AppIcon iconCls="add-first-icon" notSvg={true}/>
                </AppButton>
                <div className="bottom-caption">{this.props.caption}</div>
            </div>
        );
    }
});

