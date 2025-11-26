Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CorporateUserConfirmationAlert = React.createClass({
    propTypes: {
        iconCls: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        onSubmit: React.PropTypes.func,
        messageText: React.PropTypes.oneOfType([React.PropTypes.string, React.PropTypes.node]),
        displayIcon: React.PropTypes.bool,
        displayYesButton:React.PropTypes.bool,
        displayNoButton:React.PropTypes.bool,
        yesButtonText:React.PropTypes.string,
        noButtonText:React.PropTypes.string,
        displayIllustrationUrl:React.PropTypes.string,
        toIncludeCloseButton:React.PropTypes.bool,
        buttonSetting:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            messageText: "Are you Sure?",
            iconCls: "icon-questions",
            displayIcon: true,
            displayNoButton:true,
            displayYesButton:true,
            yesButtonText:"common.yesButton",
            noButtonText:"common.noButton",
            ctrCls: "",
            displayIllustrationUrl: "",
            toIncludeCloseButton: false,
            buttonSetting: false
        };
    },

    render: function () {
         var  yesButton = this.props.displayYesButton  ? (<AppButton buttonCls={this.props.buttonSetting? "new-btn submit-btn secondary-button" : "new-btn submit-btn"} clickHandler={this.props.onSubmit} buttonLabel={this.props.yesButtonText}/>) : "";

         var noButton = this.props.displayNoButton  ? (<AppButton buttonCls={this.props.buttonSetting? "new-btn cancel-btn" : "new-btn cancel-btn secondary-button"} clickHandler={this.props.onCancel} buttonLabel={this.props.noButtonText}/>) : "";
        var illustration = this.props.displayIllustrationUrl ? (<div className={"illustration-container"}>
                                                                    <SkilltronUI.util.SlickImage ctrCls="highlight-image" imageUrl={this.props.displayIllustrationUrl}/>
                                                                </div>) : "";
        var closeButton = this.props.toIncludeCloseButton ? (<AppButton buttonIconCls="corp-close-icon"
                                                                        buttonCls="close-button" clickHandler={this.props.onCancel} isNewIcon={true}/>) : "";
        return (
            <div className={"corp-user-confirm-box {0}".format(this.props.ctrCls)}>
                <div className="box-content">
                    {closeButton}
                    {illustration}
                    <div className="message">
                        {this.props.messageText}
                    </div>
                     <div className="buttons-container">
                         {yesButton}
                         {noButton}
                     </div>
                 </div>
             </div>
        );



    }
});
