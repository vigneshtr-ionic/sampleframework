import DisprzDropdown from "../../../components/disprz-components/Dropdown/DisprzDropdown";
import InfoIconTooltip from '../../../components/InfoIconTooltip';
import CertificateBuilderDesignView from './CertificateBuilderDesignView';

class CertificatesBuilderView extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            designsAvailable: [],
            viewState: 1,
            updatingConfig: 0,
            certificateConfiguration: this.props.user.getModuleCertificateConfiguration(), // 1: Application & Design Listing 2: Template Builder
            quickPreviewTemplateId: 0,
            loadingState: 2
        };

        // Bind methods
        this.showFetchingMessage = this.showFetchingMessage.bind(this);
        this.showEmptyData = this.showEmptyData.bind(this);
        this.showData = this.showData.bind(this);
        this.renderTabbedCertificatesView = this.renderTabbedCertificatesView.bind(this);
        this.onTabSelection = this.onTabSelection.bind(this);
        this.renderCertificateSettings = this.renderCertificateSettings.bind(this);
        this.renderCertificateAnalytics = this.renderCertificateAnalytics.bind(this);
        this.onGetSavedDesigns = this.onGetSavedDesigns.bind(this);
        this.onDesignSave = this.onDesignSave.bind(this);
        this.switchToTemplateDesigner = this.switchToTemplateDesigner.bind(this);
        this.getModuleTypeSettingsView = this.getModuleTypeSettingsView.bind(this);
        this.updateCertificateConfig = this.updateCertificateConfig.bind(this);
    }

    showFetchingMessage() {
        return (
            <div className="admin-certificate-analytics-empty-view text-center certificates-view-ctr">
                <div className="spinner"/>
                <div className="loading-message">
                    {S.getLocaleText("admin.certificatesView.loadingTemplateDesignLabel")}
                </div>
            </div>
        );
    }

    showEmptyData() {
        return (<SkilltronUI.util.EmptyDataView ctrCls="" iconCls="icon-certificate"
                                                displayMsg={"No Certificates Configured yet"}/>);
    }

    showData() {
        return this.renderTabbedCertificatesView();
    }

    renderTabbedCertificatesView() {
        var tabs = [
            {
                ctrCls: "certificate-settings",
                name: S.getLocaleText("admin.certificatesView.certificateSettingLabel"),
                active: (this.state.viewState === 1 || this.state.viewState === 2),
                data: 1
            },
            {
                ctrCls: "certificate-analytics",
                name: S.getLocaleText("admin.certificatesView.certificateAnalyticsLabel"),
                active: (this.state.viewState === 3),
                data: 3
            }
        ];
        var tabContent = this.state.viewState === 3 ? this.renderCertificateAnalytics() : this.renderCertificateSettings();
        var tabbedComponent = (<TabbedComponent ctrCls="landing-page-tab-switcher center-tab-switch new-tabs-container" tabs={tabs} onTabSelection={this.onTabSelection}/>);
        return (
            <div className={`admin-certificates-section certificates-admin-view ${this.state.viewState === 2 ? 'certificate-builder-view' : ''}`}>
                {this.state.viewState !== 2 && tabbedComponent}
                {tabContent}
            </div>
        );
    }

    onTabSelection(tabNum, tabData) {
        this.setState({
            viewState: tabData
        });
    }

    renderCertificateSettings() {
        return (
            <div className={`certificates-view-ctr ${this.state.viewState !== 2 ? 'certificate-prime-view' : ''}`}>
                {this.state.viewState === 1 && this.getModuleTypeSettingsView()}
                <CertificateBuilderDesignView 
                    user={this.props.user}
                    onGetSavedDesigns={this.onGetSavedDesigns}
                    onConfigure={this.switchToTemplateDesigner}
                    quickPreviewTemplateId={this.state.quickPreviewTemplateId}
                    onPreviewClose={() => this.setState({ quickPreviewTemplateId: 0 })}
                    onSave={this.onDesignSave}
                />
            </div>
        );
    }

    renderCertificateAnalytics() {
        return (
            <SkilltronUI.view.corporate.certificates.AdminCertificateAnalytics
                user={this.props.user}
                userContext={this.props.userContext}
            />
        );
    }

    onGetSavedDesigns(designsAvailable) {
        var state = {
            designsAvailable: designsAvailable
        };
        if (designsAvailable.length === 0) {
            state['loadingState'] = 3; // Assuming 3 is FETCHED_BUT_EMPTY
        }
        this.setState(state);
    }

    onDesignSave() {
        this.setState({
            viewState: 1
        });
    }

    switchToTemplateDesigner() {
        this.setState({
            viewState: 2
        });
    }

    getModuleTypeSettingsView() {
        var moduleTypes = Skilltron.model.skill.SkillModule.getCertificateContextAndNames();
        var moduleNodes = this.state.certificateConfiguration.map((config, index) => {
            var moduleType = moduleTypes.find(function (moduleData) {
                return moduleData.moduleType === config.moduleType;
            });
            let configuredTemplateOptions = [
                {value: "0", label: S.getLocaleText("admin.certificatesView.notSetOptionLabel")}
            ];
            this.state.designsAvailable.forEach(function (design) {
                if (design?.designConfiguration?.isConfigured) {
                    configuredTemplateOptions.push({
                        value: `${design?.templateId}`,
                        label: design?.name || ""
                    });
                }
            });
            var designInfo = this.state.designsAvailable.find(function (designData) {
                return designData.templateId === config.preferredCertificateDesignIds[0];
            });

            var previewBtn = config.preferredCertificateDesignIds.length !== 0 ? (
                <div
                    className={"quick-preview"}
                    onClick={() => {
                        this.setState({
                            quickPreviewTemplateId: config.preferredCertificateDesignIds[0]
                        });
                    }}
                > 
                    {S.getLocaleText("admin.certificatesBuilder.previewLabel")} 
                </div>
            ) : null;

            var previewUrl = designInfo ? designInfo.thumbnailImageUrl : 'https://via.placeholder.com/1124x794';

            var selectedTemplate = config.preferredCertificateDesignIds.length === 0
                ? {value: "0", label: S.getLocaleText("admin.certificatesView.notSetOptionLabel")}
                : {
                    value: `${config.preferredCertificateDesignIds[0]}`,
                    label: designInfo?.name || ""
                };

            return (
                <div className="setting-node" key={index}>
                    <div className="cell">
                        <div
                            className={"loading-spinner {0}".format(this.state.updatingConfig === moduleType.moduleType ? "" : "hide")}/>
                            <div className="module-type-container">
                                <div className="module-type">{moduleType.typeName}</div>
                                {previewBtn}
                            </div>
                            <DisprzDropdown
                                uniqueId={`1749118177322${index}`}
                                key={index}
                                items={configuredTemplateOptions}
                                value={selectedTemplate?.value}
                                onChange={(selectedConfig) => this.updateCertificateConfig({
                                    value: parseInt(selectedConfig.value),
                                    moduleType: moduleType.moduleType
                                })}
                                canShowTickIcon={true}
                                isDisabled={false}
                                menuPlacement={"bottom"}
                            />
                    </div>
                </div>
            );
        }, this);

        return (
            <div className={"certificate-settings-ctr {0}".format(this.state.viewState === 2 ? '' : 'visible')}>
                <div className="certificate-builder-header mapping">
                    <div className="icon-holder">
                        <AppIcon iconCls={"certificates-mapping-icon"} 
                                ctrCls={"certificate-icon"}
                                isNewIcon={true}/>
                    </div>
                    <div className="heading-text header-with-info">
                        <span>{S.getLocaleText("admin.certificatesBuilder.certificatesMapping")}</span>
                        <InfoIconTooltip
                            tooltipCls={"certificate-builder-tooltip"}
                            position={Skilltron.model.PositionTypes.RIGHT}
                            tooltipMessage={S.getLocaleText("admin.certificatesBuilder.certificatesMappingInfo")} />
                    </div>
                </div>
                <div className="settings-ctr">{this.state.designsAvailable.length > 0 && moduleNodes}</div>
            </div>
        );
    }

    updateCertificateConfig(updatedConfig) {
        var applicationSettings = [];
        var me = this;
        this.setState({
            updatingConfig: updatedConfig.moduleType
        });
        var updatedConfiguration = [];

        applicationSettings = this.props.user.applicationSettings.map(function (settingData) {
            if (settingData.settingId === Skilltron.model.ApplicationSettingTypes.MODULE_CERTIFICATE_PREFERENCES) {
                var temp = JSON.parse(settingData.settingValue);
                temp.forEach(function (moduleConfig) {
                    if (moduleConfig.moduleType === updatedConfig.moduleType) {
                        if (updatedConfig.value === 0) {
                            moduleConfig.preferredCertificateDesignIds = [];
                        } else {
                            moduleConfig.preferredCertificateDesignIds = [updatedConfig.value];
                        }
                    }
                });
                updatedConfiguration = temp;
                settingData.settingValue = JSON.stringify(temp);
                return settingData;
            }
            return settingData;
        });

        var certificateSettings = this.props.user.applicationSettings.find(function (settingData) {
            return settingData.settingId === Skilltron.model.ApplicationSettingTypes.MODULE_CERTIFICATE_PREFERENCES;
        });

        var saveApplicationSettings = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveApplicationSettings"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify([certificateSettings]),
            callback: function (data) {
                var result = JSON.parse(data);
                me.setState({
                    certificateConfiguration: updatedConfiguration,
                    updatingConfig: 0
                });
                me.props.user.setUserApplicationSettings(applicationSettings);
            }
        });

        saveApplicationSettings.submitRequest({
            errorHandler: function (errorCode,errorText,erroMsg) {
                var response = JSON.parse(erroMsg);
                var errorMsg = S.getLocaleText("connectivityHelper.somethingWentWrong");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: response?.message || errorMsg
                });
                me.setState({
                    certificateConfiguration: updatedConfiguration,
                    updatingConfig: 0
                });
            }
        });
    }

    render() {
        if (this.state.loadingState === 1) {
            return this.showFetchingMessage();
        } else if (this.state.loadingState === 3) { // Assuming 3 is FETCHED_BUT_EMPTY
            return this.showEmptyData();
        } else {
            return this.showData();
        }
    }
}

export default CertificatesBuilderView;