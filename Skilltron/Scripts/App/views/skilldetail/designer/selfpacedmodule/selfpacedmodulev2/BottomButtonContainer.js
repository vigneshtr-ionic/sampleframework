Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

SkilltronUI.view.skilldetail.designer.BottomButtonContainer = React.createClass({
    render: function () {
        return <div className={"bottom-button-container"}>
            {this.props.children}
        </div>
    }
});