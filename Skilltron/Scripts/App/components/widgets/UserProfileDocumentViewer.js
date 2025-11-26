Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.UserProfileDocumentViewer = React.createClass({
    propTypes: {
        documentLink: React.PropTypes.string,
        closeHandler: React.PropTypes.func,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            documentLink: "",
            closeHandler: Utils.emptyFn,
            ctrCls: ""
        }
    },

    render: function () {
        return (
            <div className={"profile-doc-ctr " + this.props.ctrCls}>
                <iframe className="doc-iframe" src={this.props.documentLink}></iframe>
                <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                           buttonCls="overlay-close"/>
            </div>);
    }
});