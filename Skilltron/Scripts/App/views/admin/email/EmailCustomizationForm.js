/**
 * Created by ragu on 09-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailCustomizationForm = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        emailTypeId: React.PropTypes.number.isRequired,
        onCancel: React.PropTypes.func,
        onDone: React.PropTypes.func,
        emailFooterImageUrl: React.PropTypes.string.isRequired
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onDone: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Customize EmailType, 2 - Show Email Template preview  3 - Email Preference saved
            emailSubject: "",
            emailHeaderText: "",
            emailFooterText: "",
            allowedPlaceHolders: [],
            invalidPlaceHolders: [],
            isCustomized: false,
            isEnabled: false,
            restoreDefaultsConfirmation: false,
            showPlaceHolders: false
        };
    },

    componentDidMount: function () {
        var me = this;
        var emailFooterImageUrl = this.props.emailFooterImageUrl;
        var getEmailDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/getEmailPreferenceDetail/{0}"
                .format(this.props.emailTypeId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var emailPreferenceDetail = JSON.parse(data);
                var placeHoldersArray = emailPreferenceDetail.emailPlaceHolders.split(",");
                me.setState({
                    loadingState: emailPreferenceDetail.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    emailSubject: emailPreferenceDetail.emailSubject,
                    emailHeaderText: String.lineBreakToNewline(emailPreferenceDetail.emailHeaderText),
                    emailFooterText: String.lineBreakToNewline(emailPreferenceDetail.emailFooterText),
                    isEnabled: emailPreferenceDetail.isEnabled,
                    isCustomized: emailPreferenceDetail.isCustomized,
                    emailTypeDescription: emailPreferenceDetail.emailTypeDescription,
                    allowedPlaceHolders: placeHoldersArray
                });
            }
        });
        getEmailDetail.submitRequest();
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", S.getLocaleText("admin.emailCustomization.form.fetchingMessage"), true);
    },

    showEmptyData: function () {
        return this.getCenteredMessageDisplay("", S.getLocaleText("admin.emailCustomization.form.emptyMessage"));
    },

    showData: function () {
        if (this.state.viewState == 2) {
            return (<SkilltronUI.view.admin.EmailTemplatePreview
                emailTypeId={this.props.emailTypeId}
                onPreviewClose={this.closePreviewMode}
                emailHeaderText={this.state.emailHeaderText}
                emailFooterText={this.state.emailFooterText}
                emailSubject={this.state.emailSubject}/>);
        } else {
            var ctrCls = "col-xs-12 col-sm-offset-1 col-sm-10 data-input-form";

            var restoreDefaultsConfirmationOverlay = "";
            if (this.state.restoreDefaultsConfirmation) {
                restoreDefaultsConfirmationOverlay = (
                    <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            messageText={S.getLocaleText("admin.emailCustomization.form.localizedOverlay.restoreDefaultConfirmation")}
                            onSubmit={this.restoreEmailTemplateDefaults}
                            onCancel={this.removeRestoreDefaultsConfirmation}
                        />
                    </SkilltronUI.util.LocalizedOverlay>);
            }

            var placeHolderValidationErrorOverlay = "";
            if (this.state.invalidPlaceHolders.length > 0) {
                placeHolderValidationErrorOverlay = (
                    <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                        <SkilltronUI.util.CorporateUserConfirmationAlert 
                        messageText={S.getLocaleText("admin.emailCustomization.form.localizedOverlay.invalidPlaceholders").format(this.state.invalidPlaceHolders.join(", "))}
                        yesButtonText={"common.okayButton"}
                        onSubmit={this.hidePlaceHoldersErrorMessage}
                        displayNoButton={false}
                        />

                    </SkilltronUI.util.LocalizedOverlay>);
            }

            var emailPlaceHoldersOverlay = "";
            if (this.state.showPlaceHolders) {
                var placeHoldersContent = (
                    <p>
                        {S.getLocaleText("admin.emailCustomization.form.usePlaceholderText")}
                        <span className="place-holders">
                            {this.getFormattedPlaceHoldersDisplay(this.state.allowedPlaceHolders)}
                        </span>
                        <br/><br/>
                        {S.getLocaleText("admin.emailCustomization.form.usePlaceholderTextExample")}
                    </p>);
                emailPlaceHoldersOverlay = (
                    <SkilltronUI.util.LocalizedOverlay>
                        <div className="user-alert">
                            <AppIcon iconCls="icon-questions" ctrCls="alert-notification-icon not-themed"/>
                            <div className="text-center">
                                {placeHoldersContent}
                            </div>
                            <AppButton buttonIconCls="icon-okay" buttonLabel="common.okayButton"
                                       clickHandler={this.hidePlaceHoldersOverlay}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>);
            }

            var buttons = [];
            if (this.state.viewState === 1) {
                buttons.push(<AppButton buttonLabel="common.cancelButton" clickHandler={this.cancelOutOfCustomization}
                                        buttonCls="secondary-button text-uppercase" buttonIconCls="icon-close-delete"
                                        key="2"/>);
                buttons.push(<AppButton buttonLabel="common.saveButton"
                                        buttonCls="action text-uppercase" buttonIconCls="icon-save"
                                        key="3" clickHandler={this.saveEmailTemplate}
                                        disabled={!this.isEmailFormValid()}/>);
                buttons.push(<AppButton
                    buttonLabel={S.getLocaleText("admin.emailCustomization.form.revertToDefaultButtonLabel")}
                    clickHandler={this.showRestoreDefaultsConfirmation}
                    buttonCls="text-uppercase" buttonIconCls="icon-reupload"
                    disabled={!this.state.isCustomized}
                    key="1"/>);
            } else {
                buttons.push(<AppButton buttonLabel="common.doneButton" clickHandler={this.exitCustomizationPostSave}
                                        buttonCls="text-uppercase" buttonIconCls="icon-okay"
                                        key="4"/>);
            }

            var emailTypeDescription = Skilltron.app.TerminologyHelper.curateTerms(Skilltron.app.TerminologyHelper.replaceToConditionalTerms(this.state.emailTypeDescription));
            return (
                <div className="row v-span-viewport-below-top-bar email-preference-form data-input-form"
                     key={this.state.isCustomized}>
                    <div className={ctrCls}>
                        <div className="text-center form-heading">
                            {S.getLocaleText("admin.emailCustomization.form.emailTemplateHeading").format(emailTypeDescription)}
                            <AppButton clickHandler={this.showPlaceHoldersOverlay}
                                       buttonCls="text-uppercase icon-only" buttonIconCls="icon-questions"/>
                        </div>
                        <div className="email-template-form-container">
                            <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                labelItem={S.getLocaleText("admin.emailCustomization.form.emailSubjectTitle")}
                                                                placeholder={S.getLocaleText("admin.emailCustomization.form.emailSubjectPlaceholder")}
                                                                ref="emailSubjectRef"
                                                                ctrCls="input-item" isRequired={true}
                                                                value={this.state.emailSubject}
                                                                onChange={this.requestChange("emailSubject", "emailSubjectRef")}
                                                                focused={true}/>
                            {this.props.emailTypeId !== Skilltron.model.EmailTypes.LEARNER_RECOMMENDATION_EMAIL ? <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                labelItem={S.getLocaleText("admin.emailCustomization.form.emailHeaderTitle")}
                                                                placeholder={S.getLocaleText("admin.emailCustomization.form.emailHeaderPlaceholder")}
                                                                ref="emailHeaderTextRef"
                                                                ctrCls="input-item" isRequired={true}
                                                                onChange={this.requestChange("emailHeaderText", "emailHeaderTextRef")}
                                                                value={this.state.emailHeaderText}/> : ""}
                            <div className="email-body-link text-center">
                                <span>{S.getLocaleText("admin.emailCustomization.form.previewTextPartOne")}</span>
                                <AppButton buttonLabel="common.preview" buttonCls="text-uppercase"
                                           clickHandler={this.showEmailTemplatePreview} buttonIconCls="icon-view2"/>
                                <span>{S.getLocaleText("admin.emailCustomization.form.previewTextPartTwo")}</span>
                            </div>
                            <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                labelItem={S.getLocaleText("admin.emailCustomization.form.signatureTitle")}
                                                                placeholder={S.getLocaleText("admin.emailCustomization.form.signaturePlaceholder")}
                                                                ref="emailFooterTextRef"
                                                                ctrCls="input-item" isRequired={true}
                                                                onChange={this.requestChange("emailFooterText", "emailFooterTextRef")}
                                                                value={this.state.emailFooterText}/>
                            <p className="email-perview-note">
                                <span>* </span>
                                Always remember to preview and check when editing an email template.
                            </p>   
                        </div>
                        
                        <div className="button-container text-center">
                            {buttons}
                        </div>
                        {emailPlaceHoldersOverlay}
                        {restoreDefaultsConfirmationOverlay}
                        {placeHolderValidationErrorOverlay}
                    </div>
                </div>);
        }
    },

    cancelOutOfCustomization: function () {
        this.props.onCancel(this.state.isCustomized);
    },

    exitCustomizationPostSave: function () {
        this.props.onDone(this.state.isCustomized);
    },

    saveEmailTemplate: function (event) {
        var invalidPlaceHolders = this.checkForInvalidPlaceHolders();
        if (invalidPlaceHolders.length === 0) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.emailCustomization.form.saveInProgress")});
            var parameters = {
                emailTypeId: this.props.emailTypeId,
                emailSubject: this.state.emailSubject.sanitizeForXSS(),
                emailHeaderText: String.newlineToLineBreak(this.state.emailHeaderText.sanitizeForXSS()),
                emailFooterText: String.newlineToLineBreak(this.state.emailFooterText.sanitizeForXSS()),
                isEnabled: this.state.isEnabled,
                isCustomized: true
            };

            var me = this;
            var saveEmailPreferenceConfig = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/saveClientEmailPreference"),
                parameterString: JSON.stringify(parameters),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        viewState: 3,
                        isCustomized: true,
                        invalidPlaceHolders: []
                    });
                }
            });
            saveEmailPreferenceConfig.submitRequest();
        } else {
            this.setState({
                invalidPlaceHolders: invalidPlaceHolders
            });
        }
    },

    checkForInvalidPlaceHolders: function () {
        var placeHolderRegex = /{{\s*(.*?)\s*}}/g;

        var emailSubjectPlaceHolders = this.state.emailSubject.match(placeHolderRegex) || [];
        var emailHeaderTextPlaceHolders = this.state.emailHeaderText.match(placeHolderRegex) || [];
        var emailFooterTextPlaceHolders = this.state.emailFooterText.match(placeHolderRegex) || [];
        var allPlaceHoldersUsed = [].concat(emailSubjectPlaceHolders, emailHeaderTextPlaceHolders, emailFooterTextPlaceHolders);

        var invalidPlaceHolders = [];
        allPlaceHoldersUsed.forEach(function (usedPlaceHolder) {
            var usedPlaceHolderText = usedPlaceHolder.replace("{{", "").replace("}}", "");
            if (!usedPlaceHolderText.startsWith("#") && !usedPlaceHolderText.startsWith("/")) {
                if (this.state.allowedPlaceHolders.indexOf(usedPlaceHolderText) < 0) {
                    invalidPlaceHolders.push(usedPlaceHolder);
                }
            }
        }, this);

        return invalidPlaceHolders;
    },

    getFormattedPlaceHoldersDisplay: function (placeHolders) {
        placeHolders = placeHolders || [];
        var formattedPlaceHolders = placeHolders.map(function (placeHolderText) {
            return "\n- {{{0}}}".format(placeHolderText);
        }, this);
        return formattedPlaceHolders;
    },

    hidePlaceHoldersErrorMessage: function () {
        this.setState({
            invalidPlaceHolders: []
        });
    },

    isEmailFormValid: function () {
        return (this.state.emailSubject.length > 0 && (this.props.emailTypeId === Skilltron.model.EmailTypes.LEARNER_RECOMMENDATION_EMAIL || this.state.emailHeaderText.length > 0)
            && this.state.emailFooterText.length > 0);
    },

    showRestoreDefaultsConfirmation: function () {
        this.setState({restoreDefaultsConfirmation: true});
    },

    removeRestoreDefaultsConfirmation: function () {
        this.setState({
            restoreDefaultsConfirmation: false
        });
    },

    restoreEmailTemplateDefaults: function () {
        this.setState({
            restoreDefaultsConfirmation: false
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.emailCustomization.form.revertInProgress")});

            var me = this;
            var revertToDefaultProcess = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/revertEmailPreferenceToDefault/{0}"
                    .format(this.props.emailTypeId)),
                callback: function (data) {
                    var defaultEmailTemplate = JSON.parse(data);
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        viewState: 1,
                        emailSubject: defaultEmailTemplate.emailSubject,
                        emailHeaderText: String.lineBreakToNewline(defaultEmailTemplate.emailHeaderText),
                        emailFooterText: String.lineBreakToNewline(defaultEmailTemplate.emailFooterText),
                        isEnabled: defaultEmailTemplate.isEnabled,
                        isCustomized: defaultEmailTemplate.isCustomized,
                        emailTypeDescription: defaultEmailTemplate.emailTypeDescription
                    });
                }
            });
            revertToDefaultProcess.submitRequest();
        });
    },

    showEmailTemplatePreview: function () {
        var invalidPlaceHolders = this.checkForInvalidPlaceHolders();
        if (invalidPlaceHolders.length === 0) {
            this.setState({
                viewState: 2
            });
        } else {
            this.setState({
                invalidPlaceHolders: invalidPlaceHolders
            });
        }
    },

    closePreviewMode: function () {
        this.setState({
            viewState: 1
        });
    },

    showPlaceHoldersOverlay: function () {
        this.setState({
            showPlaceHolders: true
        });
    },

    hidePlaceHoldersOverlay: function () {
        this.setState({
            showPlaceHolders: false
        });
    }

});
