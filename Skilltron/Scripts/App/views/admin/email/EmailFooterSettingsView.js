Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailFooterSettingsView = React.createClass({
    propTypes: {
        onCancel: React.PropTypes.func,
        onDone: React.PropTypes.func,
    },

    getInitialState: function () {
        var emailFooterConfig = Skilltron.app.StaticDataHelper.getDataFromCache("emailFooterConfigurations"),
            emailFooterImageUrl = "",
            imageAlignment = "right";
        if (emailFooterConfig && emailFooterConfig.isFooterConfigurationFetched === true) {
            emailFooterImageUrl = emailFooterConfig.emailFooterImageUrl;
            imageAlignment = emailFooterConfig.imageAlignment;
        }
        return {
            emailFooterImageUrl: emailFooterImageUrl,
            imageAlignment: imageAlignment,
            updateKey: new Date().valueOf()
        };
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onDone: Utils.emptyFn
        }
    },

    componentDidMount: function () {
        var emailFooterConfig = Skilltron.app.StaticDataHelper.getDataFromCache("emailFooterConfigurations");
        if (emailFooterConfig && emailFooterConfig.isFooterConfigurationFetched === true) {
            // do nothing
        }
        else {
            this.getEmailFooterTemplate();
        }
    },

    getEmailFooterTemplate: function(){
        var me= this;
        Skilltron.app.AppHelper.showLoadingMask();
        var getEmailFooterSettings = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/getEmailFooterSettings"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                var emailFooterImageUrl = response.emailFooterImageUrl ? response.emailFooterImageUrl : "";
                var imageAlignment = response.imageAlignment ? response.imageAlignment : "right";
                var emailFooterConfig = Utils.extend({
                    emailFooterImageUrl: emailFooterImageUrl,
                    imageAlignment: imageAlignment,
                    isFooterConfigurationFetched: true
                });
                me.setState({
                    emailFooterImageUrl: emailFooterImageUrl,
                    imageAlignment: imageAlignment,
                    updateKey: new Date().valueOf()
                }, function () {
                    Skilltron.app.StaticDataHelper.setDataInCache("emailFooterConfigurations", emailFooterConfig);
                    Skilltron.app.AppHelper.hideLoadingMask();
                })
            }
        });
        getEmailFooterSettings.submitRequest();
    },

    getAlignmentOptions: function () {
        return [{
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.alignmentOptionsLabel.right"),
                value: "right"
            },
            {
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.alignmentOptionsLabel.left"),
                value: "left"
            },
            {
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.alignmentOptionsLabel.center"),
                value: "center"
            }]
    },

    render: function () {
        var aligmentOptions = this.getAlignmentOptions();
     
        return (<div className={"emailsettings-container data-input-form"}>
           <div className={"email-footer-settings-container"}>
               <div className="text-center email-footer-settings-header">
                   {S.getLocaleText("admin.emailCustomization.emailSettingsView.settingsfooterImage")}
               </div>
               <div className="row">
                  <div className="col-xs-6">
                     <SkilltronUI.util.RequiredField labelItem={S.getLocaleText("admin.emailCustomization.form.footerImageTitle")} ctrCls={"input-item"}>
                        <SkilltronUI.util.ImageSelectorAndCropper
                            key={this.state.updateKey}
                            label={S.getLocaleText("admin.emailCustomization.form.imageSelectorAndCropperLabel")}
                            browseButtonLabel={S.getLocaleText("admin.emailCustomization.form.imageSelectorAndCropperLabel")}
                            defaultImageUrl={this.state.emailFooterImageUrl}
                            ctrCls={"input-item "}
                            browseButtonCls="small-btn"
                            autoCropArea={1}
                            onReady={this.setEmailFooterImage}
                            onSelectionCancelled={this.removeEmailFooterImage}
                            onImageError={this.removeEmailFooterImage} />
                         <SkilltronUI.util.ResumableJS key={"email-footer-image-upload"}
                                                       ref={"emailFooterImageUpload"}
                                                       onUploadComplete={this.proceedToSaveEmailTemplate}
                                                       contextType ={Skilltron.model.FileProcessing.FileContextTypes.EMAIL_SETTINGS} />
                     </SkilltronUI.util.RequiredField>
                 </div>
                 <div className="col-xs-6 text-left">
                    <div className="input-label-item">{S.getLocaleText("admin.emailCustomization.emailSettingsView.imageAlignment")}</div>
                          <SelectControl key={new Date().valueOf()}
                               className={"type-selector user-context-dropdown"}
                               value={this.state.imageAlignment}
                               onChange={this.setImageAlignment}
                               options={aligmentOptions}/>
                    </div>
                </div>
                <div className="text-center">
                 <AppButton buttonLabel="common.cancelButton" clickHandler={this.cancelOutOfSettings}
                    buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                    key="1"/>
                 <AppButton buttonLabel="common.saveButton" clickHandler={this.saveEmailTemplate}
                    buttonCls="action" buttonIconCls="icon-save"
                    key="2" disabled={!this.isEmailFormValid()}/>
               </div>
              </div>
              </div>
             );
    },

    saveEmailTemplate: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.emailCustomization.emailSettingsView.savingEmailFooterSettingsMsg")});
        var imageFile = Skilltron.app.SimpleFileHelper.convertDataURLToFile(this.state.emailFooterImageUrl);
        this.refs.emailFooterImageUpload.addFile(imageFile);
    },

    isEmailFormValid: function () {
        return (this.state.emailFooterImageUrl.length > 0 && !this.state.emailFooterImageUrl.startsWith("http"));
    },

    cancelOutOfSettings: function () {
        this.props.onCancel();
    },

    setEmailFooterImage: function (footerImageUrl) {
        this.setState({
            emailFooterImageUrl: footerImageUrl
        });
    },

    removeEmailFooterImage: function () {
        this.setEmailFooterImage("");
    },

    setImageAlignment: function (alignment) {
        this.setState({
            imageAlignment: (alignment !== null) ? alignment.value : ""
        });
    },

    proceedToSaveEmailTemplate: function () {
        var me = this;
        var emailFooterSettingParams = {
            emailFooterImageUrl: this.state.emailFooterImageUrl,
            imageAlignment: this.state.imageAlignment
        };
        var parameters = JSON.stringify(emailFooterSettingParams);
        var emailFooterConfig = Utils.extend(emailFooterSettingParams, {
            isFooterConfigurationFetched: true
        });
        var updateEmailFooterUrl = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/saveEmailFooterSettings"),
                parameterString: parameters,
                callback: function (data) {
                    Skilltron.app.StaticDataHelper.setDataInCache("emailFooterConfigurations", emailFooterConfig);
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.onDone();
                }
            });
        updateEmailFooterUrl.submitRequest(); 
    }
});