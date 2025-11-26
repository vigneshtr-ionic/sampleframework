Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.PlatformHelpTrigger = React.createClass({
    propTypes: {
        helpVideoLink: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        buttonText: React.PropTypes.string,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            buttonText: ""
        };
    },

    render: function () {
        var buttonText = this.props.buttonText || S.getLocaleText("skillDetailedView.creation.watchTutorial");
        return (
            <AppButton buttonLabel={buttonText} buttonCls={"platform-help cta-button " +  this.props.ctrCls}
                       buttonIconCls={"icon-video"}
                       clickHandler={this.openHelpLink}/>);
    },

    triggerHelpVideo: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    <div className="user-alert full-height">
                        <iframe className={"embedded-iframe"} src={this.props.helpVideoLink}
                                allow="accelerometer; autoplay; encrypted-media; gyroscope; picture-in-picture"
                                allowfullscreen/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            ),
            onRender: function () {
            }
        });
    },

    openHelpLink: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.triggerHelpVideo();
    }

});
