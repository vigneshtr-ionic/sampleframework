/**
 * Created by ragu on 19-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailTemplatePreview = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        emailTypeId: React.PropTypes.number.isRequired,
        emailHeaderText: React.PropTypes.string,
        emailFooterText: React.PropTypes.string,
        emailFooterImage: React.PropTypes.string,
        onPreviewClose:React.PropTypes.func
    },

    getInitialState: function () {
        return {
            emailTemplateString: ""
        };
    },

    componentDidMount: function () {
        var me = this;
        var parameters = {
            emailSubject:this.props.emailSubject.sanitizeForXSS(),
            emailTypeId: this.props.emailTypeId,
            emailHeaderText: String.newlineToLineBreak(this.props.emailHeaderText.sanitizeForXSS()),
            emailFooterText: String.newlineToLineBreak(this.props.emailFooterText.sanitizeForXSS())
        };
        var getEmailTemplate = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/fetchEmailTemplateString"),
            parameterString: JSON.stringify(parameters),
            callback: function (emailTemplateString) {
                me.setState({
                    loadingState: emailTemplateString.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    emailTemplateString: emailTemplateString
                });
            }
        });
        getEmailTemplate.submitRequest({
            errorHandler: function(){
                me.props.onPreviewClose();
            }
        });
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", S.getLocaleText("admin.emailCustomization.emailTemplatePreview.fetchingMessage"), true);
    },

    showEmptyData: function () {
        return (
                <SkilltronUI.util.EmptyDataView displayMsg={S.getLocaleText("admin.emailCustomization.emailTemplatePreview.emptyMessage")}
                    displayAddBtn={true} btnLabel={S.getLocaleText("common.goBack")} onAdd={this.props.onPreviewClose}/>
        );
    },

    showData: function () {
        return (
            <div className="row v-span-viewport-below-top-bar email-preview-content">
                <iframe ref="emailPreviewFrame" className="email-template-render-frame"></iframe>
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.goBack" clickHandler={this.props.onPreviewClose}
                               buttonCls="text-uppercase secondary-button" buttonIconCls="icon-back"/>
                </div>
            </div>
        );
    },

    componentDidUpdate:function()
    {
        var emailTemplate = this.state.emailTemplateString;
        if (this.refs.emailPreviewFrame){
            this.refs.emailPreviewFrame.contentWindow.document.write(emailTemplate);
        }
    }



});
