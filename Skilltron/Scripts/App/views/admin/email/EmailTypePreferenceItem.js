/**
 * Created by ragu on 17-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailTypePreferenceItem = React.createClass({
    propTypes: {
        emailTypeId: React.PropTypes.number.isRequired,
        emailTypeDescription: React.PropTypes.string,
        isEnabled: React.PropTypes.bool,
        isCustomized: React.PropTypes.bool,
        onCustomization: React.PropTypes.func,
        emailTypes:React.PropTypes.object,
        configData:React.PropTypes.object,
        onConfigChange:React.PropTypes.func,
        isDisabled: React.PropTypes.bool,
        user:React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getDefaultProps:function(){
        return {
            emailTypeDescription:"",
            isEnabled:false,
            isCustomized:false,
            onCustomization:Utils.emptyFn,
            emailTypes:{},
            configData:{},
            onConfigChange:Utils.emptyFn,
            isDisabled:false
        }
        
    },

    getInitialState: function () {
        return {
            beingSaved: false,
            isEnabled: this.props.isEnabled,
            showSettings:false

        };
    },

    render: function () {
        var enabledIndicator;
        if (this.state.beingSaved) {
            enabledIndicator = <div className="loading-spinner enabled-status" />;
        } else {
            enabledIndicator =
                <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.state.isEnabled}
                                           disabled={this.props.isDisabled}
                                           onCheckboxChange={this.updatePreferenceEnabledStatus}/>;
        }

        var customizeButtonLabel = this.props.isCustomized ? S.getLocaleText("common.edit") : S.getLocaleText("admin.common.customize"),
            customizeButtonIconCls = this.props.isCustomized ? "icon-edit" : "icon-activities";

        return (
            <li className={"list-item not-clickable email-type-preference-item item-with-settings {0}".format(this.props.isDisabled ? "disabled" : "")}>
                {enabledIndicator}
                <div className="email-type-description">
                    {Skilltron.app.TerminologyHelper.curateTerms(Skilltron.app.TerminologyHelper.replaceToConditionalTerms(this.props.emailTypeDescription))}
                </div>
                <div className="buttons-container">
                {this.emailsNeedSettingsOption.includes(this.props.emailTypeId) ? this.renderSettingsOption() : ""}
                <AppButton buttonLabel={customizeButtonLabel}
                           buttonCls="customize-btn"
                           buttonIconCls={customizeButtonIconCls}
                           buttonData={this.props.emailTypeId}
                           disabled={this.props.isDisabled}
                           clickHandler={this.props.onCustomization} />
                
                </div>
                {this.state.showSettings ? this.renderSettings() : ""}
            </li>);
    },

    renderSettings:function(){
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay email-settings-form-overlay">
                <SkilltronUI.view.admin.EmailTypeSettingsForm 
                        emailTypeId={this.props.emailTypeId} 
                        onCancel={this.onSettingsClose} 
                        emailTypes={this.props.emailTypes} 
                        configData={this.props.configData}
                        onConfigChange={this.props.onConfigChange}
                        user={this.props.user}
                        userContext={this.props.userContext}
                />
            </SkilltronUI.util.LocalizedOverlay>
        )
    },


    updatePreferenceEnabledStatus: function (checkedStatus, event) {
        this.setState({
            beingSaved: true
        }, function () {
            var parameters = JSON.stringify({
                emailTypeId: this.props.emailTypeId,
                isEnabled: !checkedStatus
            });
            var me = this;
            var updateEmailPreference = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/saveEmailPreferenceStatus"),
                parameterString: parameters,
                callback: function (data) {
                    me.setState({
                        beingSaved: false,
                        isEnabled: !checkedStatus
                    }, function () {
                        if (!checkedStatus && this.emailsNeedSettingsOption.includes(me.props.emailTypeId)) {
                            me.showSettings();
                        }
                    });
                }
            });
            updateEmailPreference.submitRequest();
        });
    },

    showSettings:function(){
        this.setState({
            showSettings:true
        });
    },

    onSettingsClose:function(){
        var configData = this.props.configData ? this.props.configData : {};
        var enrollmentLength = configData.enrollmentTypes ? (configData.enrollmentTypes.length === 0) : true;
        var journeyEnrollmentLength = configData.journeyEnrollmentType ? (configData.journeyEnrollmentType.length === 0) : true;
        var journeysToIncludeLength = configData.journeysToInclude ? (configData.journeysToInclude.length === 0) : true;
        var managerTypesToCcLength = configData.managerTypesToCc ? (configData.managerTypesToCc.length === 0) : true;
        var moduleTypesLength = configData.moduleTypes ? (configData.moduleTypes.length === 0) : true;
        var selectedJourneysLength = configData.selectedJourneys ? (configData.selectedJourneys.length === 0) : true;
        var specificJourneyNamesLength = configData.specificJourneyNames ? (configData.specificJourneyNames.length === 0) : true;
        var specificJourneysLength = configData.specificJourneys ? (configData.specificJourneys.length === 0) : true;
        if(enrollmentLength && journeyEnrollmentLength && journeysToIncludeLength && managerTypesToCcLength && moduleTypesLength && selectedJourneysLength && specificJourneyNamesLength && specificJourneysLength && !this.contentRetirementEmails.includes(this.props.emailTypeId)){
            this.updatePreferenceEnabledStatus(true)
        }
        this.setState({
            showSettings:false
        });
    },

    renderSettingsOption:function(){

        return (<AppButton buttonLabel={S.getLocaleText("common.settings")} buttonCls="settings-btn"
        buttonIconCls={""}
        clickHandler={this.showSettings} />);
    },

    emailsNeedSettingsOption: [
        Skilltron.model.EmailTypes.LEARNER_RECOMMENDATION_EMAIL,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_TRAINER,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_ADMIN,
        Skilltron.model.EmailTypes.MODULE_SUMMARY,
        Skilltron.model.EmailTypes.PERIODIC_JOURNEY_SUMMARY,
        Skilltron.model.EmailTypes.OJT_COMPLETION
    ],

    contentRetirementEmails: [
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_TRAINER,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_ADMIN
    ],

});
