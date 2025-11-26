Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ModalScreenDisplay = React.createClass({
    render: function () {
        return <div className="center-message text-center" style={{ height: "100vh", backgroundColor: "cadetblue", color: "white", paddingTop: "50vh" }}>
            {this.props.message}
        </div>;
    }
});
