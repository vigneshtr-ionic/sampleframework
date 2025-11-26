Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.SelfPacedModulePublishing = React.createClass({
    mixins: [SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        viewMode: React.PropTypes.number,
        moduleToPublish: React.PropTypes.object.isRequired,
        onCancel: React.PropTypes.func,
        onPublish: React.PropTypes.func,
        onCertificateSettingsUpdate: React.PropTypes.func,
        onLockUpdate: React.PropTypes.func,
        onSequenceUpdate: React.PropTypes.func,
        onCompletionSettingUpdate: React.PropTypes.func,
        onPrivateSettingsUpdate: React.PropTypes.func,
        onThemeUpdate: React.PropTypes.func,
        canEdit: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            viewMode: 1, // 1 - Publishing a Module, 2 - Change Publish Settings for an already published Module, 3 - Adding New learners, 4 - import users screen from excel
            onCancel: Utils.emptyFn,
            onCertificateSettingsUpdate: Utils.emptyFn,
            onLockUpdate: Utils.emptyFn,
            onSequenceUpdate: Utils.emptyFn,
            onPublish: Utils.emptyFn,
            onPrivateSettingsUpdate: Utils.emptyFn,
            onThemeUpdate: Utils.emptyFn,
            viewState: 1, // 1 - Publishing, 2 - Select Learners widget
            canEdit: true
        };
    },

    getInitialState: function () {
        // Default Due date is 11:55 PM of the day, 5 days from today
        var currentDueDate = this.props.moduleToPublish.moduleDueDate,
            defaultDueDateMoment = moment().hours(23).minutes(55).add(5, "days");

        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        var selfPacedCertificate = certificatePreference.find(function (certificate) {
            return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
        });

        var selectedCertificateDesign;
        if (this.props.moduleToPublish.selectedCertificateDesign) {
            selectedCertificateDesign = this.props.moduleToPublish.selectedCertificateDesign;
        } else {
            selectedCertificateDesign = (selfPacedCertificate) ? selfPacedCertificate.preferredCertificateDesignIds[0] : 0;
        }

        return {
            moduleDueDate: currentDueDate ? moment(currentDueDate) : defaultDueDateMoment,
            selectedPublishType: Skilltron.model.skill.SkillModule.getDefaultSelfPacedModuleAudiencePublishOption(), // 1 - Learners under Skill, 2 - 1 + Additional Learners, 3 - Custom set, 0 - No Learners enrolled
            additionalLearners: null,
            allowedModuleOptions: [],
            selectedLearners: [],
            selectedPreReqModuleIds: this.props.moduleToPublish.preRequisiteModules.map(function (module) {
                return {
                    value: module.moduleId,
                    label: module.name
                };
            }),
            selectedRemedialModuleIds: this.props.moduleToPublish.moduleRemedials.map(function (module) {
                return {
                    value: module.moduleId,
                    label: module.name
                };
            }),
            isModuleVisibleToNewLearners: this.props.viewMode === 1 ? false : this.props.moduleToPublish.autoPublish,
            moduleAudiences: [],
            localFileSelector: null,
            inviteesListParsingInProgress: false,
            viewMode: this.props.viewMode,
            availableAttendees: [],
            isCertificateAvailable: this.props.moduleToPublish.isCertificateAvailable,
            isDueLockNeeded: this.props.moduleToPublish.isDueLockNeeded,
            searchWidgetKey: false,
            maintainSequence: this.props.moduleToPublish.maintainSequence,
            isPrivate: this.props.moduleToPublish.isPrivate,
            availableCertificates: [],
            selectedCertificateDesign: selectedCertificateDesign,
            selectedTheme: this.props.moduleToPublish.selectedTheme,
            isSavingCertificate: false,
            isSavingTheme: false,
            shouldDisplayRemedialModules: false,
            availableRemedialModules: [],
            udfRestrictedRemedials: [],
            showUdfRestrictedRemedialAlert: false,
            selectedAction: 0,
            fetchingRemedials: false
        }
    },

    componentDidMount: function () {
        var me = this;

        // Ajax call to get the potential list of pre-req modules for the user to select
        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPotentialPreRequisiteModules/{0}"
                .format(this.props.moduleToPublish.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allowedModulesData = JSON.parse(data), allowedModuleOptions = [];
                allowedModulesData.forEach(function (moduleData) {
                    var moduleEntity = new Skilltron.model.skill.SkillModule(moduleData);
                    allowedModuleOptions.push({
                        value: moduleEntity.moduleId,
                        moduleName: moduleEntity.name,
                        label: "{0} {1}".format(moduleEntity.name, moduleEntity.isDraft() ? S.getLocaleText("moduleDetailedView.modulepublish.notPublished") : ""),
                        disabled: moduleEntity.isDraft(),
                        preReqDependencies: moduleData.preRequisiteModules.map(function (m) {
                            return m.moduleId
                        })
                    });
                });
                me.setState({
                    allowedModuleOptions: allowedModuleOptions
                }, function () {
                    me.getAvailableCertificates();
                    if (me.props.user.isRemedialModulesEnabled()) {
                        me.checkAndGetRemedialModules();
                    }
                    if (me.props.viewMode === 3) {
                        me.getModuleAudiences();
                    }
                });
            }
        });
        getModulesOperation.submitRequest();
    },

    getAvailableCertificates: function () {
        var me = this,
            getSavedDesigns = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getCertificationDesigns"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    response.forEach(function (data) {
                        data.designConfiguration = JSON.parse(data.designConfiguration);
                    });
                    me.setState({
                        availableCertificates: response
                    });
                }
            });
        getSavedDesigns.submitRequest();
    },

    getModuleAudiences: function () {
        var me = this;
        var getModuleAudiencesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleAudienceList/{0}"
                .format(this.props.moduleToPublish.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var audiences = JSON.parse(data);
                me.setState({
                    moduleAudiences: audiences
                });
            }
        });
        getModuleAudiencesOperation.submitRequest();
    },

    render: function () {
        var ctrCls = "col-xs-12 col-sm-10 col-sm-offset-1 col-lg-8 col-lg-offset-2 " +
            "publish-options-selector data-input-form ";

        ctrCls += (this.props.canEdit || this.props.user.canPublishSelfPacedModules()) ? "" : "disable-edit";
        if (this.state.inviteesListParsingInProgress) {
            var infoFetchMessage = S.getLocaleText("common.processingExcel");
            return <SkilltronUI.util.EmptyDataView ctrCls={ctrCls + "excel-process"}
                                                   iconCls="icon-whiteboard"
                                                   displayMsg={infoFetchMessage}
                                                   displayAddBtn={false}/>;
        }
        if (this.state.viewState === 2) {
            return this.renderLearnerSelection();
        }
        if (this.state.viewState === 4) {
            var usersForImport = this.state.usersForImport;
            var defaultUsers = this.state.selectedLearners, me = this;
            if (usersForImport.length > 0) {
                usersForImport.forEach(function (user) {
                    user.isSelectable = function (data) {
                        return me.props.moduleToPublish.authorUserId !== data.userId;
                    };
                    user.notSelectableReason = function (data) {
                        if (data.userStatus === 2) {
                            return S.getLocaleText("skillDetailedView.creation.selfpacedimportMessage");
                        }
                        if (data.userName.length === 0) {
                            return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                        }
                        if (defaultUsers.contains(data.userId)) {
                            return S.getLocaleText("skillDetailedView.creation.existsWaring");
                        }
                        if (me.props.moduleToPublish.authorUserId === data.userId) {
                            return "This user is the author of this {0}".format(S.getLocaleText("common.module"));
                        }
                        return "";
                    };
                });
                return (<SkilltronUI.util.SearchWidget ctrCls={ctrCls}
                                                       rowsData={this.state.usersForImport}
                                                       identifierColumn="userId"
                                                       needHorizontalScroll={true}
                                                       onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                                       isPagingNeeded={true}
                                                       title={this.getSearchWidgetTitle}
                                                       proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                       onProcessSelection={this.selectLearners}
                                                       onCancel={this.backToPublishing}
                                                       columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>);
            }
        }
        /*var additionalLearnersButtonText = "{0} Additional Learners".format(
            this.state.additionalLearners === null ? "Few" : this.state.additionalLearners.length),*/
        var learnerText = this.state.selectedLearners.length === 1 ?
            S.getLocaleText("common.learner") : S.getLocaleText("common.learners"),
            learnersButtonText = this.state.selectedLearners.length === 0 ?
                S.getLocaleText("moduleDetailedView.modulepublish.selectedLearnersButtonLabel") :
                "{0} {1}".format(this.state.selectedLearners.length, learnerText);


        var heading = this.state.viewMode === 1 ?
            S.getLocaleText("moduleDetailedView.modulepublish.newSettingsHeading") :
            S.getLocaleText("moduleDetailedView.modulepublish.changeSettingsHeading");

        ctrCls += (this.state.viewMode !== 1) ? " published-mode " : "";

        //var addMoreLearnerBtn = "";
        if (this.state.viewMode === 3) {
            heading = S.getLocaleText("moduleDetailedView.modulepublish.addnewlearnerheading");
        }

        /*if (this.state.viewMode === 2 && this.props.canEdit) {
            addMoreLearnerBtn = <AppButton buttonLabel={S.getLocaleText("skillDetailedView.addlearners")}
                                           buttonCls="classroom-main-btn"
                                           buttonIconCls="icon-add2"
                                           clickHandler={this.showAddLearnerPanel}/>;
        }*/


        var publishingTypesSelection = "";
        if (this.state.viewMode === 1) {
            publishingTypesSelection = (
                <div className="input-item">
                    <SkilltronUI.util.RequiredField>
                        <div className="section-heading label-text mandatory-heading">
                            {S.getLocaleText("moduleDetailedView.modulepublish.targetLearnersOptionText")}
                        </div>
                    </SkilltronUI.util.RequiredField>
                    <ul>
                        <li className={"list-item " + (this.state.selectedPublishType === 1 ? "selected" : "")}
                            onClick={this.selectPublishType} data-publishtype={1}>
                            <SkilltronUI.util.Checkbox checked={this.state.selectedPublishType === 1}/>
                            <span className="publish-option-text">
                                {S.getLocaleText("moduleDetailedView.modulepublish.allLearnersText")}
                            </span>
                        </li>
                        {/*<li className={"list-item not-clickable list-item-disabled " + (this.state.selectedPublishType === 2 ? "selected" : "")}
                 onClick={Utils.emptyFn} data-publishtype={2}>
                 <SkilltronUI.util.Checkbox checked={this.state.selectedPublishType === 2}/>
                 <span className="publish-option-text">
                 All learners enrolled for this Skill +
                 <AppButton buttonLabel={additionalLearnersButtonText}/>
                 </span>
                 </li>*/}
                        <li className={"list-item learner-addition " + (this.state.selectedPublishType === 3 ? "selected" : "")}
                            onClick={this.selectPublishType} data-publishtype={3}>
                            <SkilltronUI.util.Checkbox checked={this.state.selectedPublishType === 3}/>
                            <AppButton buttonLabel={learnersButtonText}
                                       clickHandler={this.showLearnerSelection}/>
                            <span className={"or-label"}>OR</span>
                            <SkilltronUI.util.UserImportButton ctrCls={"add-participant-btn"}
                                                               buttonLabel={"Import Users"}
                                                               clickHandler={this.promptForUserImportExcelFileSelection}
                                                               toolTipLabel={"Download the User Import template"}/>
                        </li>
                    </ul>
                </div>);
        }
        var addMoreLearnerPanel = "", groupedDueDates = "", dueDateSelector = "", preRequisiteAndAvailableSettings = "",
            remedialModulesSelector = "";

        if (this.state.viewMode === 3) {
            addMoreLearnerPanel = this.renderAddMoreUserForm();
            groupedDueDates = this.renderPastDueDates();
        } else {
            if (this.state.fetchingRemedials) {
                remedialModulesSelector = <div className="loading-spinner"/>;
            }
            else if (this.state.availableRemedialModules.length > 0) {
                remedialModulesSelector = <div className="input-item">
                    <div className="section-heading label-text">
                        {S.getLocaleText("moduleDetailedView.modulePublish.remedialModuleLabel")}
                    </div>
                    <SelectControl className="module-pre-req-selector"
                                   key={this.state.selectedRemedialModuleIds.length}
                                   backspaceToRemoveMessage={""}
                                   placeholder={S.getLocaleText("moduleDetailedView.modulepublish.preRequisiteModulesSelectPlaceHolder")}
                                   multi={true} value={this.state.selectedRemedialModuleIds}
                                   options={this.state.availableRemedialModules}
                                   onChange={this.handleRemedialModuleSelection}/>
                    {this.renderUdfRestrictionsMessage()}
                </div>
            }
            dueDateSelector = (<div className="input-item">
                <div className="section-heading label-text">
                    {S.getLocaleText("moduleDetailedView.modulepublish.dueDateSectionHeading")}
                </div>
                <SkilltronUI.util.RequiredField>
                    <div
                        className="label-text">{S.getLocaleText("moduleDetailedView.modulepublish.dueByText")}</div>
                    <SkilltronUI.util.DateTimePicker ctrCls="module-due-date"
                                                     placeholder={S.getLocaleText("common.dateAndTime")}
                                                     initialValue={this.state.moduleDueDate}
                                                     disallowPastDateSelection={true}
                                                     onDateChange={this.setModuleDueDate}
                                                     autoOpenOnValidation={false}/>
                    <div className="label-text">{this.getDueByMessage()}</div>
                </SkilltronUI.util.RequiredField>
            </div>);


            preRequisiteAndAvailableSettings = (<div className={"prerequestandavailablesettings"}>
                <div className="input-item">
                    <div className="section-heading label-text">
                        {S.getLocaleText("moduleDetailedView.modulepublish.preRequisiteModulesText")}
                    </div>
                    <SelectControl className="module-pre-req-selector"
                                   backspaceToRemoveMessage={""}
                                   placeholder={S.getLocaleText("moduleDetailedView.modulepublish.preRequisiteModulesSelectPlaceHolder")}
                                   multi={true} value={this.state.selectedPreReqModuleIds}
                                   options={this.state.allowedModuleOptions}
                                   onChange={this.handleModuleSelection}/>
                </div>
                {remedialModulesSelector}
                <div className="input-item">
                    <div className="section-heading label-text">
                        {S.getLocaleText("moduleDetailedView.modulepublish.advancedOptionsText")}
                    </div>
                    <div className="module-visibility-section">
                        <SkilltronUI.util.Checkbox cls="visibility-checkbox" key={new Date().valueOf()}
                                                   checked={this.state.isModuleVisibleToNewLearners}
                                                   onCheckboxChange={this.changeModuleVisibility}/>
                        <div className="publish-option-text">
                            {S.getLocaleText("moduleDetailedView.modulepublish.newLearnersAccessText")}
                        </div>
                        {this.getModuleVisibilityDescription()}
                    </div>
                </div>
            </div>);
        }

        return (
            <div className={ctrCls}>
                <div className="form-heading">{heading}</div>
                {publishingTypesSelection}
                {this.renderThemesOptions()}
                {this.renderCertificateSettings()}
                {this.renderSequenceSettings()}
                {this.renderPrivateSettings()}
                {dueDateSelector}
                {this.renderLockSettings()}
                {groupedDueDates}
                {addMoreLearnerPanel}
                {preRequisiteAndAvailableSettings}
                {
                    (!this.props.user.canPublishSelfPacedModules()) ? "" :
                        <div className="button-container text-center  creation-btns highlighted">
                            {/*<AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                                       buttonIconCls="icon-close-delete" clickHandler={this.props.onCancel}/>*/}
                            {/* {addMoreLearnerBtn}*/}
                            {this.getMainActionButton()}
                        </div>
                }
            </div>
        );
    },

    promptForUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },
    onLocalFileSelected: function () {
        var me = this;
        this.setState({
            inviteesListParsingInProgress: true
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}".format(this.props.moduleToPublish.moduleId, this.props.moduleToPublish.skillId)),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    if (parsedResult.message !== "[]") {
                        var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                        resultUsers.forEach(function (userData) {
                            //var userObject = new Skilltron.model.User(userData);
                            usersForImport.push(userData);
                        });
                        me.setState({
                            usersForImport: usersForImport,
                            viewState: 4,
                            inviteesListParsingInProgress: false
                        });
                    } else {
                        me.setState({
                            inviteesListParsingInProgress: false,
                            viewState: 1
                        }, function () {
                            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
                        });
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        inviteesListParsingInProgress: false,
                        viewState: 1
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },


    renderCertificateSettings: function () {
        if (!this.props.canEdit || this.state.viewMode === 3) { // ViewMode 3 is Adding more learner form, should not display this there
            return "";
        }
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        var selfPacedCertificate = certificatePreference.find(function (certificate) {
            return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
        });
        if (selfPacedCertificate && selfPacedCertificate.preferredCertificateDesignIds.length > 0) {
            var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
            var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
            moduleMeta.isCertificateAvailable = !this.state.isCertificateAvailable;
            moduleMeta.selectedCertificateDesign = (!this.state.isCertificateAvailable) ? this.state.selectedCertificateDesign : 0;
            moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
            var saveDownloadableOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
                parameterString: JSON.stringify(moduleToUpdate)
            });
            var previewBtn = (this.state.isCertificateAvailable) ?
                <AppButton buttonLabel={"Preview Certificate"} buttonCls=""
                           buttonIconCls={""} clickHandler={this.showCertificatePreview}/> : "";
            return <div className="input-item certificate-settings certificate-design-selector">
                <SkilltronUI.view.activity.OptionManipulator
                    key={"{0}-{1}-{2}-{3}-{4}".format(this.state.isDueLockNeeded, this.state.maintainSequence, this.state.isPrivate, this.state.isCertificateAvailable)}
                    ctrCls="hidden-xs certificate-manipulator"
                    isOptionAllowed={this.state.isCertificateAvailable}
                    optionText={"Add a certificate to this course"}
                    callBack={this.updateCertificateState}
                    saveOperation={saveDownloadableOperation}/>
                {this.renderCertificateOptions()}
                {previewBtn}
            </div>;
        } else {
            return "";
        }
    },


    renderThemesOptions: function () {
        var themeConfiguration = this.props.user.getModuleThemesConfiguration();
        var themeSelector = "";
        if (themeConfiguration && themeConfiguration.length > 0) {
            if (this.state.isSavingTheme) {
                return <div className="loading-spinner"/>;
            }
            var themeOptions = themeConfiguration.map(function (theme) {
                return {label: theme.themeName, value: theme.themeId};
            });
            themeOptions = [{label: S.getLocaleText("common.selectLabel"), value: 0}].concat(themeOptions);

            themeSelector = <div className={"input-item certificate-settings theme-container"}>
                <div className="input-item theme-selection">
                    <div className="section-heading label-text">
                        {"Select Theme"}
                    </div>
                    <SelectControl className="theme-selector"
                                   clearable={false}
                                   searchable={false}
                                   value={this.state.selectedTheme}
                                   options={themeOptions}
                                   onChange={this.updateSelectedTheme}/>
                </div>
                <span className={"theme-note"}>
                    <AppIcon iconCls={"icon-required-field"} ctrCls={"note-icon"}/>
                    {"Theme is available on mobile only"}
                </span>
            </div>;
        }
        return themeSelector;
    },

    updateSelectedTheme: function (selectedTheme) {
        this.setState({
            isSavingTheme: true
        }, function () {
            var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
            var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
            moduleMeta.selectedTheme = selectedTheme.value;
            moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
            var me = this;
            var saveSelectedThemeOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
                parameterString: JSON.stringify(moduleToUpdate),
                callback: function (response) {
                    me.setState({
                        selectedTheme: selectedTheme.value,
                        isSavingTheme: false
                    }, function () {
                        me.props.onThemeUpdate(selectedTheme.value);
                    });
                }
            });
            saveSelectedThemeOperation.submitRequest();
        });
    },

    renderCertificateOptions: function () {
        var availableCertificates = "";
        if (this.state.availableCertificates.length > 0 && this.state.isCertificateAvailable) {
            if (this.state.isSavingCertificate) {
                return <div className="loading-spinner"></div>;
            }
            var certificateOptions = this.state.availableCertificates.map(function (certificate) {
                return {label: "Certificate Template {0}".format(certificate.templateId), value: certificate.templateId}
            });
            availableCertificates = <SelectControl className=""
                                                   clearable={false}
                                                   searchable={false}
                                                   value={this.state.selectedCertificateDesign}
                                                   options={certificateOptions}
                                                   onChange={this.updateSelectedCertificate}/>
        }
        return availableCertificates;
    },

    updateSelectedCertificate: function (selectedCertificate) {
        this.setState({
            isSavingCertificate: true
        }, function () {
            var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
            var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
            moduleMeta.isCertificateAvailable = this.state.isCertificateAvailable;
            moduleMeta.selectedCertificateDesign = selectedCertificate.value;
            moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
            var me = this;
            var saveSelectedCertificateOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
                parameterString: JSON.stringify(moduleToUpdate),
                callback: function (response) {
                    me.setState({
                        selectedCertificateDesign: selectedCertificate.value,
                        isSavingCertificate: false
                    }, function () {
                        me.props.onSelectedCertificateUpdate(selectedCertificate.value);
                    });
                }
            });
            saveSelectedCertificateOperation.submitRequest();
        });
    },


    renderPrivateSettings: function () {
        if (!this.props.canEdit || this.props.moduleToPublish.authorUserId !== this.props.user.userId || this.state.viewMode === 3) {  // ViewMode 3 is
            // Adding more
            // learner form, should not display this there
            return "";
        }
        var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
        var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
        moduleMeta.isPrivate = !this.state.isPrivate;
        moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
        var saveDownloadableOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });
        return <div className="input-item certificate-settings">
            <SkilltronUI.view.activity.OptionManipulator
                key={"{0}-{1}-{2}-{3}-{4}".format(this.state.isDueLockNeeded, this.state.maintainSequence, this.state.isPrivate, this.state.isCertificateAvailable)}
                ctrCls="hidden-xs certificate-manipulator"
                isOptionAllowed={this.state.isPrivate}
                optionText={S.getLocaleText("skillDetailedView.creation.privateSettingLabel")}
                callBack={this.onPrivateSettingsUpdate}
                saveOperation={saveDownloadableOperation}/>
        </div>;
    },

    renderLockSettings: function () {
        if (!this.props.canEdit || this.state.viewMode === 3) {  // ViewMode 3 is Adding more learner form, should not display this there
            return "";
        }
        var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
        var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
        moduleMeta.isDueLockNeeded = !this.state.isDueLockNeeded;
        moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
        var saveDownloadableOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });
        return <div className="input-item certificate-settings">
            <SkilltronUI.view.activity.OptionManipulator
                key={"{0}-{1}-{2}-{3}".format(this.state.isDueLockNeeded, this.state.maintainSequence, this.state.isPrivate, this.state.isCertificateAvailable)}
                ctrCls="hidden-xs certificate-manipulator"
                isOptionAllowed={this.state.isDueLockNeeded}
                optionText={S.getLocaleText("skillDetailedView.creation.dueLockLabel")}
                callBack={this.updateLockSetting}
                saveOperation={saveDownloadableOperation}/>
        </div>;
    },

    renderSequenceSettings: function () {
        if (!this.props.canEdit || this.state.viewMode === 3) {  // ViewMode 3 is Adding more learner form, should not display this there
            return "";
        }
        var moduleToUpdate = Object.assign({}, this.props.moduleToPublish);
        var moduleMeta = this.props.moduleToPublish.getMetaInformationObject() || {};
        moduleMeta.maintainSequence = !this.state.maintainSequence;
        moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
        var saveSequenceSettingsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });
        return <div className="input-item certificate-settings">
            <SkilltronUI.view.activity.OptionManipulator
                key={"{0}-{1}-{2}-{3}".format(this.state.isDueLockNeeded, this.state.maintainSequence, this.state.isPrivate, this.state.isCertificateAvailable)}
                ctrCls="hidden-xs certificate-manipulator"
                isOptionAllowed={this.state.maintainSequence}
                optionText={"Maintain the sequence of activities using the Mandatory flag"}
                callBack={this.updateSequenceSetting}
                saveOperation={saveSequenceSettingsOperation}/>
        </div>;
    },

    updateCertificateState: function (state) {
        this.setState({
            isCertificateAvailable: state
        }, function () {
            this.props.onCertificateSettingsUpdate(state);
        });
    },

    onPrivateSettingsUpdate: function (state) {
        this.setState({
            isPrivate: state
        }, function () {
            this.props.onPrivateSettingsUpdate(state);
        });
    },

    updateSequenceSetting: function (state) {
        this.setState({
            maintainSequence: state
        }, function () {
            this.props.onSequenceUpdate(state);
        });
    },

    updateLockSetting: function (state) {
        this.setState({
            isDueLockNeeded: state
        }, function () {
            this.props.onLockUpdate(state);
        });
    },

    checkAndGetRemedialModules: function () {
        var quizActivities = this.props.moduleToPublish.activities.filter(function (activity) {
            return activity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ;
        });
        if (quizActivities.length > 0) {
            var mandatoryQuizzes = quizActivities.filter(function (quiz) {
                var quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(quiz.metaInformation));
                return quizSettings.isMandatoryPassEnabled(quiz.isMandatory);
            });
            this.setState({
                shouldDisplayRemedialModules: mandatoryQuizzes.length > 0
            }, function () {
                if (mandatoryQuizzes.length > 0) {
                    this.getRemedialModules();
                }
            });
        }
        else {
            this.setState({
                shouldDisplayRemedialModules: false
            });
        }
    },

    getRemedialModules: function () {
        this.setState({
            fetchingRemedials: true
        }, function () {
            var me = this;
            var getRemedialModulesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesForRemedial/{0}".format(this.props.moduleToPublish.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var response = JSON.parse(data);
                    var responses = response.map(function (response) {
                        return {
                            value: response.moduleId,
                            label: "{0} ({1})".format(response.name, response.skillName),
                            data: response
                        };
                    });
                    me.setState({
                        fetchingRemedials: false,
                        availableRemedialModules: responses
                    });
                }
            });
            getRemedialModulesOperation.submitRequest();
        });
    },

    showCertificatePreview: function () {
        var certificateObject = {
            dbPointer: this.props.user.dbPointer,
            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
            moduleName: this.props.moduleToPublish.name,
            templateId: this.state.selectedCertificateDesign
        };
        var certificateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/generateModuleCertificatePreview/{0}#toolbar=0&navpanes=0&scrollbar=0".format(btoa(JSON.stringify(certificateObject))));
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"certificate-display"}>
                <AppButton buttonCls="" buttonIconCls="icon-wrong"
                           clickHandler={function () {
                               Skilltron.app.AppHelper.hideUserAlert();
                           }}/>
                <div className="user-alert full-height">
                    <iframe src={certificateUrl} className="certificate-iframe"/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    renderPastDueDates: function () {
        if (this.state.moduleAudiences.length > 0) {
            var groupedUsers = this.state.moduleAudiences.groupBy(function (audience) {
                return moment.utc(audience.completionDueDate).local().format("MMM D, Y [at] HH:mm");
            });

            var dueDateText = "";
            if (groupedUsers.length > 1) {
                dueDateText = S.getLocaleText("moduleDetailedView.modulepublish.duedatestext").format(groupedUsers.length);
            } else if (groupedUsers.length === 1) {
                dueDateText = S.getLocaleText("moduleDetailedView.modulepublish.oneduedatetext");
            }

            return (<div className={"due-dates"}>
                {dueDateText}
                {this.renderUsersGroupedByDueDates()}
            </div>);
        } else {
            return "";
        }
    },

    renderUsersGroupedByDueDates: function () {
        var groupedUsers = this.state.moduleAudiences.groupBy(function (audience) {
            return moment.utc(audience.completionDueDate).local().format("MMM D, Y [at] HH:mm");
        });

        var learnersData = [];

        groupedUsers.forEach(function (learnerData) {
            var learners = learnerData.values.map(function (value) {
                return value.userFullName;
            });
            learners = learners.sort();
            var learnersElement = "";
            if (learners.length > 2) {
                learnersElement = (<div className={"col-xs-6 noleft-padding column"}>
                    <b>{"{0}".format(learners.splice(0, 2).join(", "))}</b> and <b className={"more-text"}
                                                                                   title={"{0}".format(learners.join(", "))}>{"{0} more".format(learners.length)}</b>
                </div>);
            } else {
                learnersElement = (<div className={"col-xs-6 noleft-padding column"}>
                    <b>{"{0}".format(learners.join(", "))}</b>
                </div>);
            }

            learnersData.push(<div className={"col-xs-12 no-padding data-row"} key={learnerData.key}>
                {learnersElement}
                <div className={"col-xs-6 column"}>
                    {"{0} {1}".format(JSON.parse(learnerData.key), S.getLocaleText("common.hours"))}
                </div>
            </div>);
        });

        return (<div className={"group-duedate-users"}>
            <div className={"col-xs-12 no-padding headers"}>
                <div className={"col-xs-6 noleft-padding column"}>
                    {S.getLocaleText("common.learners")}
                </div>
                <div className={"col-xs-6 column"}>
                    {S.getLocaleText("moduleDetailedView.modulepublish.dueDateSectionHeading")}
                </div>
            </div>
            <div className={"col-xs-12 content-data"}>
                {learnersData}
            </div>
        </div>)
    },

    renderAddMoreUserForm: function () {
        var addBtnLabel = S.getLocaleText("moduleDetailedView.modulepublish.addmorelearner");
        var addBtnIconCls = "icon-add2", dueDateSelector = "";
        if (this.state.selectedLearners.length > 0) {
            var learnersText = this.state.selectedLearners.length === 1 ?
                S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
            addBtnLabel = "{0} {1}".format(this.state.selectedLearners.length, learnersText);
            dueDateSelector = (
                <SkilltronUI.util.RequiredField ctrCls={"col-xs-6"}>
                    <SkilltronUI.util.DateTimePicker ctrCls="module-due-date"
                                                     placeholder={S.getLocaleText("common.dateAndTime")}
                                                     initialValue={this.state.moduleDueDate}
                                                     onDateChange={this.setModuleDueDate}/>
                </SkilltronUI.util.RequiredField>);
            addBtnIconCls = "";
        }
        return (<div className={"col-xs-12 no-padding add-morelearner"}>
            <div className={"col-xs-6 more-learner-btn-container noleft-padding"}>
                <AppButton buttonLabel={addBtnLabel} buttonCls=""
                           buttonIconCls={addBtnIconCls} clickHandler={this.showLearnerSelection}/>
            </div>
            {dueDateSelector}
        </div>);
    },

    showAddLearnerPanel: function () {
        this.setState({
            viewMode: 3
        }, function () {
            this.getModuleAudiences();
        });
    },


    renderLearnerSelection: function () {
        var availableAttendees = this.state.availableAttendees;
        if (this.state.moduleAudiences.length > 0) {
            var moduleAudienceIds = this.state.moduleAudiences.map(function (audience) {
                return audience.userId;
            });
            availableAttendees = availableAttendees.filter(function (attendee) {
                return !moduleAudienceIds.contains(parseInt(attendee.userId));
            });
        }

        var defaultList = this.state.selectedLearners;
        var selectedUsers = [], usersToExclude = [];

        if (defaultList && defaultList.length > 0) {
            for (var i = 0; i < defaultList.length; i++) {
                selectedUsers.push({userId: defaultList[i]});
            }
        }
        if (this.state.viewMode === 3) {
            usersToExclude = this.state.moduleAudiences.map(function (audience) {
                return audience.userId;
            });
        }

        // var managerColumns = this.props.user.managerTypeDefinitions.map(function (managerType) {
        //     return {
        //         key: managerType.managerTypeId,
        //         name: managerType.managerTypeName,
        //         cls: "col-sm-2 col-xs-3 live-classes-ctr",
        //         sortable: false,
        //         searchable: false,
        //         filterable: true,
        //         type: 4
        //     }
        // }, this);
        //
        // var columns = Skilltron.model.User.getUserSearchWidgetConfig().concat(managerColumns);

        {/*<SkilltronUI.util.SearchWidget rowsData={availableAttendees}*/
        }
        {/*identifierColumn="userId"*/
        }
        {/*onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}*/
        }
        {/*ctrCls="col-xs-8 col-xs-offset-2 learner-selection"*/
        }
        {/*needHorizontalScroll={true}*/
        }
        {/*isPagingNeeded={true}*/
        }
        {/*defaultSelectedList={defaultList}*/
        }
        {/*title={S.getLocaleText("moduleDetailedView.modulepublish.selectLearnersHeading")}*/
        }
        {/*onProcessSelection={this.selectLearners}*/
        }
        {/*onCancel={this.backToPublishing}*/
        }
        {/*columns={columns}/>*/
        }
        return (
            <div className="col-xs-8 col-xs-offset-2 learner-selection">
                <SkilltronUI.util.UserSelectionWidget key={this.props.moduleToPublish.skillId}
                                                      ctrCls=""
                                                      onProcessSelection={this.selectLearners}
                                                      user={this.props.user}
                                                      moduleId={this.props.moduleToPublish.moduleId}
                                                      selectedUsers={selectedUsers}
                                                      proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                      onCancel={this.backToPublishing}
                                                      extraQueryParams={{
                                                          restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                          skillFilterInfo: {
                                                              skillId: this.props.moduleToPublish.skillId,
                                                              permissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.LEARNING_SKILLS]
                                                          }
                                                      }}/>
            </div>
        );
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    showLearnerSelection: function () {
        this.setState({
            viewState: 2
        })
        // var me = this;
        // Skilltron.app.AppHelper.showLoadingMask({
        //     text: S.getLocaleText("widgets.searchWidget.fetchInProgress")
        // });
        // var getAvailableAttendeesOperation = new Heuristix.AjaxCaller({
        //     serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
        //     parameterString: JSON.stringify({
        //         skillId: this.props.moduleToPublish.skillId,
        //         skillPermissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.LEARNING_SKILLS]
        //     }),
        //     callback: function (response) {
        //         Skilltron.app.AppHelper.hideLoadingMask();
        //         response = JSON.parse(response);
        //         me.setState({
        //             availableAttendees: response,
        //             viewState: 2
        //         });
        //     }
        // });
        // getAvailableAttendeesOperation.submitRequest();
    },

    backToPublishing: function () {
        this.setState({
            viewState: 1,
            searchWidgetKey: false
        });
    },

    selectLearners: function (selectedLearners) {
        var selectedLearnersList = [];
        if (this.state.viewMode === 3) {
            var defaultList = this.state.moduleAudiences.map(function (audience) {
                return audience.userId;
            });
            var newLearners = selectedLearners.filter(function (learner) {
                return !defaultList.contains(parseInt(learner.userId));
            });
            selectedLearnersList = newLearners.map(function (learner) {
                return parseInt(learner.userId);
            });
        } else {
            selectedLearnersList = selectedLearners.map(function (learner) {
                return (this.state.viewState === 4) ? parseInt(learner.data.userId) : parseInt(learner.userId); // Data from older search widget handled here
            }, this);
        }
        this.setState({
            selectedLearners: selectedLearnersList,
            viewState: 1,
            searchWidgetKey: false
        });
    },

    getDueByMessage: function () {
        var now = moment();
        var moduleDate = moment(this.state.moduleDueDate);
        var moduleDueText = "({0})".format(S.getLocaleText("common.pastDue"));
        if (moduleDate.isSame(now, 'day')) {
            if (this.state.moduleDueDate.isAfter(moment())) {
                moduleDueText = "({0})".format(S.getLocaleText("widgets.dueDateStatusDisplay.dueToday").format(this.state.moduleDueDate.format("HH:mm")));
            }
        } else if (moduleDate.isAfter(now)) {
            if (moduleDate.diff(now, 'days') === 1) {
                moduleDueText = "(due {0})".format(this.state.moduleDueDate.fromNow());
            } else {
                moduleDueText = "(due {0})".format(moduleDate.fromNow());
            }
        }
        return moduleDueText;
    },

    getModuleVisibilityDescription: function () {
        var moduleVisibilityDescription = "";

        if (!this.state.isModuleVisibleToNewLearners) {
            moduleVisibilityDescription = (
                <div className="module-visibility-desc uncommon">
                    {S.getLocaleText("moduleDetailedView.modulepublish.restrictedAvailabilityOptionText")}
                </div>);
        } else {
            var now = moment();
            if (this.state.moduleDueDate.isBefore(now)) {
                moduleVisibilityDescription = (
                    <div className="module-visibility-desc common">
                        {S.getLocaleText("moduleDetailedView.modulepublish.availabilityOptionTextPastDue")}
                    </div>);
            } else {
                moduleVisibilityDescription = (
                    <div className="module-visibility-desc common">
                        {S.getLocaleText("moduleDetailedView.modulepublish.availabilityOptionText")
                            .format(this.state.moduleDueDate.fromNow(now, true))}
                    </div>);
            }
        }

        return moduleVisibilityDescription;
    },

    getMainActionButton: function () {
        var mainActionButton = "", buttonLabel,
            isPastDue = this.state.moduleDueDate.isBefore(moment());
        if (this.props.user.canPublishSelfPacedModules()) {
            if (this.state.viewMode === 1) {
                buttonLabel = !isPastDue ? S.getLocaleText("moduleDetailedView.modulepublish.publishButton") :
                    S.getLocaleText("moduleDetailedView.modulepublish.publishPastDueButton");
                mainActionButton =
                    <AppButton buttonLabel={buttonLabel} buttonCls="classroom-main-btn" buttonIconCls="icon-publish"
                               tooltipText={this.getPublishBtnTitleText()}
                               buttonData={1}
                               clickHandler={this.publishModule}
                               disabled={!this.isPublishingValid()}/>;
            } else if (this.state.viewMode === 3) {
                mainActionButton =
                    <AppButton buttonLabel={S.getLocaleText("common.saveButton")}
                               buttonCls="classroom-main-btn"
                               disabled={this.state.selectedLearners.length === 0}
                               buttonIconCls="icon-save"
                               clickHandler={this.addMoreLearnerstoModule}/>;
            } else {
                buttonLabel = !isPastDue ? S.getLocaleText("moduleDetailedView.modulepublish.saveChangesButton") :
                    S.getLocaleText("moduleDetailedView.modulepublish.saveChangesPastDueButton");
                mainActionButton =
                    <AppButton buttonLabel={buttonLabel} buttonCls="classroom-main-btn"
                               buttonIconCls="icon-save"
                               buttonData={2}
                               clickHandler={this.updatePublishSettings}/>;
            }
        }
        return mainActionButton;
    },

    isPublishingValid: function () {
        return this.state.selectedPublishType === 1 || (this.state.selectedPublishType === 3);
    },

    getPublishBtnTitleText: function () {
        return this.state.selectedPublishType === 1 || (this.state.selectedPublishType === 3) ? S.getLocaleText("moduleDetailedView.modulepublish.publishButton") : S.getLocaleText("moduleDetailedView.modulepublish.publishWarning")
    },

    handleModuleSelection: function (value) {
        this.setState({
            selectedPreReqModuleIds: value
        });
    },

    handleRemedialModuleSelection: function (selectedModules) {
        this.setState({
            selectedRemedialModuleIds: selectedModules
        });
    },

    setModuleDueDate: function (value) {
        var selectedDateMoment = moment(value);
        this.setState({
            moduleDueDate: selectedDateMoment
        });
    },

    selectPublishType: function (event) {
        var publishType = parseInt(event.currentTarget.getAttribute("data-publishtype"));
        if (publishType !== this.state.selectedPublishType) {
            this.setState({
                selectedPublishType: publishType,
                isModuleVisibleToNewLearners: publishType !== 3,
                selectedLearners: (publishType !== 3) ? [] : this.state.selectedLearners
            });
        }
    },

    changeModuleVisibility: function () {
        this.setState({
            isModuleVisibleToNewLearners: !this.state.isModuleVisibleToNewLearners
        });
    },

    isAnyChangeMade: function () {
        var changesAvailable = false;
        var selectedPreRequisiteModuleIds = (this.state.selectedPreReqModuleIds || []).map(function (item) {
            return item.value;
        });

        var prerequisiteModuleIdsToSave = this.filterOutInterModuleDependencies(selectedPreRequisiteModuleIds);
        if (this.state.viewMode === 1 && (prerequisiteModuleIdsToSave.length > 0 ||
                (this.state.selectedPublishType !== 1 && this.state.selectedLearners.length > 0)
                || this.state.isModuleVisibleToNewLearners)) {
            changesAvailable = true;
        }
        return changesAvailable;
    },

    getUdfRestrictedRemedialModules: function (remedialModuleIds) {
        return this.state.availableRemedialModules.filter(function (module) {
            return remedialModuleIds.contains(module.value) && module.data.discoverabilityData.udfValues.length > 0;
        });
    },

    renderUdfRestrictionsMessage: function () {
        var toRender = "";
        var selectedPreRequisiteModuleIds = (this.state.selectedRemedialModuleIds || []).map(function (item) {
            return item.value;
        });
        var udfRestrictedRemedials = this.getUdfRestrictedRemedialModules(selectedPreRequisiteModuleIds);
        if (udfRestrictedRemedials.length > 0) {
            var restrictedModuleNames = udfRestrictedRemedials.map(function (module) {
                return module.label;
            });
            toRender = <div className="module-visibility-desc remedial-info common">
                <div className={"warning-message"}>
                    <AppIcon iconCls={"icon-info"}/>
                    {S.getLocaleText("moduleDetailedView.modulepublish.udfRestrictedRemedialAlert")}
                </div>
                <span className={"module-name"}>
                    {restrictedModuleNames.join(", ")}
                </span>
            </div>
        }
        return toRender;
    },

    publishModule: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.publishingInProgress")
        });

        var selectedPreRequisiteModuleIds = (this.state.selectedPreReqModuleIds || []).map(function (item) {
            return item.value;
        });

        var selectedRemedials = (this.state.selectedRemedialModuleIds || []).map(function (module) {
            return module.value;
        });

        var prerequisiteModuleIdsToSave = this.filterOutInterModuleDependencies(selectedPreRequisiteModuleIds),
            me = this;

        var learners = this.state.selectedLearners;

        var publishConfig = {
            moduleId: this.props.moduleToPublish.moduleId,
            toAllLearnersUnderSkill: (this.state.selectedPublishType !== 3 && this.state.viewMode !== 2),
            additionalLearnerIds: this.state.additionalLearners || [],
            selectedLearnerIds: learners,
            prerequisiteModuleIds: prerequisiteModuleIdsToSave,
            moduleRemedials: selectedRemedials,
            moduleDueDate: this.state.moduleDueDate,
            autoPublish: this.state.isModuleVisibleToNewLearners
        };

        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/publish"),
            parameterString: JSON.stringify(publishConfig),
            callback: function (data) {
                if (me.props.viewMode === 2) {
                    if (prerequisiteModuleIdsToSave.length < selectedPreRequisiteModuleIds.length || !selectedPreRequisiteModuleIds.containsAll(prerequisiteModuleIdsToSave)) {
                        Skilltron.app.AppHelper.showLoadingMask({
                            text: S.getLocaleText("moduleDetailedView.modulepublish.settingsSavedWithReconciliation")
                        });
                    } else {
                        Skilltron.app.AppHelper.showLoadingMask({
                            text: S.getLocaleText("moduleDetailedView.modulepublish.settingsSaved")
                        });
                    }
                } else {
                    if (prerequisiteModuleIdsToSave.length < selectedPreRequisiteModuleIds.length || !selectedPreRequisiteModuleIds.containsAll(prerequisiteModuleIdsToSave)) {
                        Skilltron.app.AppHelper.showLoadingMask({
                            text: S.getLocaleText("moduleDetailedView.modulepublish.publishSucceededWithReconciliation")
                        });
                    } else {
                        Skilltron.app.AppHelper.showLoadingMask({
                            text: S.getLocaleText("moduleDetailedView.modulepublish.publishSucceeded")
                        });
                    }
                }

                setTimeout(function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = JSON.parse(data);
                    if (result) {
                        me.props.onPublish(me.getChangesToModule(publishConfig));
                    }
                }, 5000);
            }
        });
        publishModuleOperation.submitRequest();
    },


    updatePublishSettings: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.savingSettingsInProgress")
        });
        var selectedPreRequisiteModuleIds = (this.state.selectedPreReqModuleIds || []).map(function (item) {
            return item.value;
        });
        var selectedRemedials = (this.state.selectedRemedialModuleIds || []).map(function (module) {
            return module.value;
        });
        var prerequisiteModuleIdsToSave = this.filterOutInterModuleDependencies(selectedPreRequisiteModuleIds),
            me = this;
        var newPublishConfig = {
            moduleId: this.props.moduleToPublish.moduleId,
            prerequisiteModuleIds: prerequisiteModuleIdsToSave,
            moduleRemedials: selectedRemedials,
            moduleDueDate: this.state.moduleDueDate,
            autoPublish: this.state.isModuleVisibleToNewLearners
        };

        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updatePublishSettings"),
            parameterString: JSON.stringify(newPublishConfig),
            callback: function (data) {
                if (prerequisiteModuleIdsToSave.length < selectedPreRequisiteModuleIds.length || !selectedPreRequisiteModuleIds.containsAll(prerequisiteModuleIdsToSave)) {
                    Skilltron.app.AppHelper.showLoadingMask({
                        text: S.getLocaleText("moduleDetailedView.modulepublish.settingsSavedWithReconciliation")
                    });
                } else {
                    Skilltron.app.AppHelper.showLoadingMask({
                        text: S.getLocaleText("moduleDetailedView.modulepublish.settingsSaved")
                    });
                }

                setTimeout(function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = JSON.parse(data);
                    if (result) {
                        me.props.onPublish(me.getChangesToModule(newPublishConfig));
                    }
                }, 5000);
            }
        });
        publishModuleOperation.submitRequest();
    },


    addMoreLearnerstoModule: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.updatinglearners")
        });
        var newPublishConfig = {
            moduleId: this.props.moduleToPublish.moduleId,
            toAllLearnersUnderSkill: false,
            additionalLearnerIds: this.state.additionalLearners || [],
            selectedLearnerIds: this.state.selectedLearners,
            prerequisiteModuleIds: [],
            moduleDueDate: this.state.moduleDueDate
        };
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/addNewLearnersToModule"),
            parameterString: JSON.stringify(newPublishConfig),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    viewMode: 2
                });
            }
        });
        publishModuleOperation.submitRequest();
    },

    filterOutInterModuleDependencies: function () {
        var prerequisiteModuleIds = (this.state.selectedPreReqModuleIds || []).map(function (item) {
            return item.value;
        });
        if (prerequisiteModuleIds.length === 0) {
            return prerequisiteModuleIds;
        }

        var me = this;
        var isModuleIdInPreReqTreeOfExistingPreReqs = function (moduleId, existingPreRequisiteModuleIds) {
            // Function to recursively check if a moduleId falls in a pre-req tree
            var isModuleIdInPreReqTree = function (moduleIdToCheck, rootModuleId) {
                var existsInTree = false;
                var moduleOptionForRootModuleId = me.state.allowedModuleOptions.find(function (mo) {
                    return mo.value === rootModuleId;
                });
                moduleOptionForRootModuleId.preReqDependencies.forEach(function (preReqDependency) {
                    existsInTree = existsInTree || isModuleIdInPreReqTree(moduleIdToCheck, preReqDependency);
                });
                existsInTree = existsInTree || moduleIdToCheck === rootModuleId;
                return existsInTree;
            };

            var preReqModuleId, result = false;
            for (var i = 0; i < existingPreRequisiteModuleIds.length; i++) {
                preReqModuleId = existingPreRequisiteModuleIds[i];
                if (moduleId !== preReqModuleId && isModuleIdInPreReqTree(moduleId, preReqModuleId)) {
                    result = true;
                    break;
                }
            }
            return result;
        };

        this.state.allowedModuleOptions.forEach(function (moduleOption) {
            var thisModuleId = moduleOption.value;
            if (!prerequisiteModuleIds.contains(thisModuleId)) {
                // Do nothing
                return;
            }

            if (moduleOption.preReqDependencies.length > 0 && prerequisiteModuleIds.containsAll(moduleOption.preReqDependencies)) {
                // Remove all moduleOption.preReqDependencies from prerequisiteModuleIds
                moduleOption.preReqDependencies.forEach(Array.prototype.remove, prerequisiteModuleIds);
            }

            // If thisModuleId is a pre-req to any modules in prerequisiteModuleIds, then remove it from prerequisiteModuleIds
            if (isModuleIdInPreReqTreeOfExistingPreReqs(thisModuleId, prerequisiteModuleIds)) {
                prerequisiteModuleIds.remove(thisModuleId);
            }
        }, this);

        return prerequisiteModuleIds;
    },

    getChangesToModule: function (publishedConfig) {
        var changes = Utils.extend({}, publishedConfig);
        changes.preRequisiteModules = [];
        changes.moduleRemedials = [];
        this.state.allowedModuleOptions.forEach(function (moduleOption) {
            var moduleId = moduleOption.value;
            if (publishedConfig.prerequisiteModuleIds && publishedConfig.prerequisiteModuleIds.contains(moduleId)) {
                changes.preRequisiteModules.push({
                    moduleId: moduleId,
                    name: moduleOption.moduleName
                });
            }
        });
        this.state.availableRemedialModules.forEach(function (moduleOption) {
            var moduleId = moduleOption.value;
            if (publishedConfig.moduleRemedials && publishedConfig.moduleRemedials.contains(moduleId)) {
                changes.moduleRemedials.push({
                    moduleId: moduleId,
                    name: moduleOption.label
                });
            }
        });
        return changes;
    }

});
