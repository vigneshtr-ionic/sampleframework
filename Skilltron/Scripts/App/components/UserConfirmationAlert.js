Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.UserConfirmationAlert = React.createClass({
    propTypes: {
        iconCls: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        onSubmit: React.PropTypes.func,
        messageText: React.PropTypes.string,
        displayIcon: React.PropTypes.bool,
        displayYesButton: React.PropTypes.bool,
        displayNoButton: React.PropTypes.bool,
        yesButtonText: React.PropTypes.string,
        noButtonText: React.PropTypes.string,
        onAbort: React.PropTypes.func,
        abortButtonText: React.PropTypes.string,
        displayAbortButton: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            messageText: "Are you Sure?",
            iconCls: "icon-questions",
            displayIcon: true,
            displayNoButton: true,
            displayYesButton: true,
            yesButtonText: "common.yesButton",
            noButtonText: "common.noButton",
            onCancel: Utils.emptyFn,
            onSubmit: Utils.emptyFn,
            onAbort: Utils.emptyFn,
            abortButtonText: "Abort",
            displayAbortButton: false
        };
    },

    render: function () {
        var yesButton = this.props.displayYesButton ? (<AppButton buttonIconCls="icon-okay"
                                                                  buttonCls="positive-button"
                                                                  buttonLabel={this.props.yesButtonText}
                                                                  clickHandler={this.props.onSubmit}/>) : "";

        var noButton = this.props.displayNoButton ? (
            <AppButton buttonIconCls="icon-close-delete"
                       buttonCls={this.props.displayAbortButton ? "positive-button" : "negative-button"}
                       buttonLabel={this.props.noButtonText}
                       clickHandler={this.props.onCancel}/>) : "";

        var abortButton = this.props.displayAbortButton ? (
            <AppButton buttonIconCls="icon-close-delete"
                       buttonCls="negative-button"
                       buttonLabel={this.props.abortButtonText}
                       clickHandler={this.props.onAbort}/>) : "";

        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay {0}".format(this.props.ctrCls)}>
                <div className="confirmation-alert corp-user-confirm-box">
                    {this.props.displayIcon &&
                    <AppIcon iconCls={this.props.iconCls} ctrCls={"alert-notification-icon not-themed "}/>}
                    <div className="text-center confirmation-text">
                        {this.props.messageText}
                    </div>
                    {this.props.children}
                    {abortButton}
                    {noButton}
                    {yesButton}
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    }
});