Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CertificatesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            displayPreviewImage: 0,
            designsAvailable: [],
            viewState: 1,
            updatingConfig: 0,
            certificateConfiguration: this.props.user.getModuleCertificateConfiguration() // 1: Application & Design Listing 2: Template Builder
        };
    },

    componentDidMount: function () {
        this.setState({
            loadingState: 2,
        });
    },

    showFetchingMessage: function () {
        return (
            <div className="admin-feedback live-class-analytics full-height av-report-view-ctr">
                {this.getCenteredMessageDisplay("", "Loading Certificate Configuration", true)}
            </div>
        );
    },

    showEmptyData: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls="" iconCls="icon-certificate"
                                                displayMsg={"No Certificates Configured yet"}/>);
    },

    showData: function () {
        return this.renderTabbedCertificatesView();
    },
    renderTabbedCertificatesView:function(){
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
        var tabContent=this.state.viewState===3 ? this.renderCertificateAnalytics() : this.renderCertificateSettings();
        var tabbedComponent = (<TabbedComponent ctrCls="landing-page-tab-switcher center-tab-switch new-tabs-container" tabs={tabs} onTabSelection={this.onTabSelection}/>);
        return (
            <div className="admin-certificates-section">
                {tabbedComponent}
                {tabContent}
            </div>
        )
    },

    onTabSelection:function(tabNum,tabData){
        this.setState({
            viewState:tabData
        });
    },

    renderCertificateSettings:function(){
        return (
            <div  className="certificates-view-ctr">
                <Scrollbars>
                    <SkilltronUI.view.admin.CertificateDesignBuilder user={this.props.user}
                                                                     onGetSavedDesigns={this.onGetSavedDesigns}
                                                                     onConfigure={this.switchToTemplateDesigner}
                                                                     onSave={this.onDesignSave}/>
                    {this.getModuleTypeSettingsView()}
                </Scrollbars>
            </div>);
    },

    renderCertificateAnalytics:function(){
        return (
            <SkilltronUI.view.corporate.certificates.AdminCertificateAnalytics
                user={this.props.user}
                userContext={this.props.userContext}
            />
        );
    },

    onGetSavedDesigns: function (designsAvailable) {
        var state = {
            designsAvailable: designsAvailable
        };
        if (designsAvailable.length === 0) {
            state['loadingState'] = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        }
        this.setState(state);
    },

    onDesignSave: function () {
        this.setState({
            viewState: 1
        });
    },

    switchToTemplateDesigner: function () {
        this.setState({
            viewState: 2
        });
    },

    previewPic: function (moduleType) {
        this.setState({
            displayPreviewImage: moduleType
        });
    },

    hidePic: function () {
        this.setState({
            displayPreviewImage: 0
        });
    },


    getModuleTypeSettingsView: function () {
        var moduleTypes = Skilltron.model.skill.SkillModule.getCertificateContextAndNames();
        var moduleNodes = this.state.certificateConfiguration.map(function (config, index) {
            var moduleType = moduleTypes.find(function (moduleData) {
                return moduleData.moduleType === config.moduleType
            });
            var configuredTemplateOptions = [
                {value: 0, label: S.getLocaleText("admin.certificatesView.notSetOptionLabel"), moduleType: moduleType.moduleType}
            ];
            this.state.designsAvailable.forEach(function (design) {
                if (design.designConfiguration.isConfigured) {
                    configuredTemplateOptions.push({
                        value: design.templateId,
                        label: design?.name || "",
                        moduleType: moduleType.moduleType
                    })
                }
            });
            var designInfo = this.state.designsAvailable.find(function (designData) {
                return designData.templateId === config.preferredCertificateDesignIds[0]
            });

            var previewBtn = config.preferredCertificateDesignIds.length !== 0 ? <div
                className={"quick-preview-hover {0}".format(this.state.displayPreviewImage === moduleType.moduleType ? "active" : "")}
                onClick={this.state.displayPreviewImage !== moduleType.moduleType ? this.previewPic.bind(null, moduleType.moduleType) : this.hidePic}> {this.state.displayPreviewImage !== moduleType.moduleType ? S.getLocaleText("admin.certificatesView.quickPreviewLabel") : S.getLocaleText("admin.certificatesView.closePreviewLabel")} </div> : null;

            var previewUrl = designInfo ? designInfo.thumbnailImageUrl : 'https://via.placeholder.com/1124x794';

            selectedTemplate = config.preferredCertificateDesignIds.length === 0
                ? {moduleType: moduleType.moduleType, value: 0, label: S.getLocaleText("admin.certificatesView.notSetOptionLabel")}
                : {
                    moduleType: moduleType.moduleType,
                    value: config.preferredCertificateDesignIds[0],
                    label: designInfo?.name || ""
                }

            return (
                <div className="setting-node" key={index}>
                    <div className="module-type cell">{moduleType.typeName}</div>
                    <div className="cell">
                        <div
                            className={"loading-spinner {0}".format(this.state.updatingConfig === moduleType.moduleType ? "" : "hide")}/>
                        <SelectControl
                            value={selectedTemplate}
                            options={configuredTemplateOptions}
                            onChange={this.updateCertificateConfig}
                        />
                        {previewBtn}
                    </div>
                    <div
                        className={"preview-image-ctr  {0}".format(this.state.displayPreviewImage === moduleType.moduleType ? "display-img" : "")}>
                        <img src={previewUrl}
                             className={"certificate-preview-img {0}".format(this.state.displayPreviewImage === moduleType.moduleType ? "display-img" : "")}/>
                    </div>
                </div>)
        }, this);

        moduleNodes.unshift(
            <div className="setting-node header-node" key={moduleNodes.length}>
                <div className="module-type cell">{S.getLocaleText("admin.certificatesView.moduleTypeLabel")}</div>
                <div className="cell">{S.getLocaleText("admin.certificatesView.settingValueLabel")}</div>
            </div>
        );

        return (
            <div className={"certificate-settings-ctr {0}".format(this.state.viewState === 2 ? '' : 'visible')}>
                <div className="heading-text">Certification Settings</div>
                <div className="settings-ctr">{moduleNodes}</div>
            </div>
        );
    },

    updateCertificateConfig: function (updatedConfig) {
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
            return settingData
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


        saveApplicationSettings.submitRequest();
    }

});
