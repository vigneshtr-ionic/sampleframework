Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.CorpClassRoomModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin,SkilltronUI.mixin.LXPTrainerViewNavigationMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        componentCls: React.PropTypes.string,
        skillId: React.PropTypes.number,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        editable: React.PropTypes.bool,
        onModuleEdit: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        dependentModules: React.PropTypes.array,
        userContext: React.PropTypes.number,
        onModuleMoved: React.PropTypes.func,
        fromSearchView: React.PropTypes.bool,
        onModuleArchive: React.PropTypes.func,
        programCategoryId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            editable: false,
            componentCls: "",
            onModuleEdit: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleMoved: Utils.emptyFn,
            fromSearchView: false
        };
    },

    getInitialState: function () {
        return {
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false,
            showAvailableBatches: Utils.emptyFn,
            showSkillPicker: false,
            moduleCloneOperation: false,
            displayTransientCopiedMessage: false,
            showNotifyOptions: false,
            showArchiveConfirmation: false
        };
    },

    componentDidMount: function () {
        this.getSharableLink();
    },

    componentWillUnmount: function () {
        this.moduleSharableLink = null;
    },


    render: function () {
        var toastMsg = "";
        if (this.state.displayTransientCopiedMessage) {
            toastMsg = <div
                className="copied-transient-message">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLSuccess")}</div>;
        }
        return (
            <div className="new-classroom-module-card-container corp-module-card-container">
                <SkilltronUI.view.skilldetail.CorporateTrainerModuleItem
                    ref="card"
                    key={this.props.moduleData.moduleId}
                    editable={this.props.editable}
                    skillId={this.props.skillId}
                    dependentModules={this.props.dependentModules}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={this.props.moduleData}
                    getOptionsList={this.getOptionsForClassRoomModule}
                    onModuleClick={this.navigateToModule}
                    setActiveModule={this.props.setActiveModule}
                    itemIndex={this.props.itemIndex}
                    activeModule={this.props.activeModule}
                    isLoading={this.props.isLoading}
                    onModuleDelete={this.props.onModuleDelete}
                    fromSearchView={this.props.fromSearchView}
                />
                {this.renderOverlay()}
                {this.checkAndDisplayModuleMigrationScreen()}
                {toastMsg}
            </div>
        )

    },

    getSharableLink: function () {
        var me = this;
        var getSharableLinkRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharableLinkForModule/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var link = JSON.parse(response);
                me.moduleSharableLink = link;
            }
        });
        getSharableLinkRequest.submitRequest();
    },

    renderOverlay: function () {
        return this.state.showOverlay ?
            (<div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    {this.state.showDeleteConfirmation ? this.renderNewDeleteConfirmation() : ""}
                    {this.state.showArchiveConfirmation ? this.renderArchiveConfirmation() : ""}
                </SkilltronUI.util.LocalizedOverlay>
            </div>) : "";
    },


    onDeleteSubmit: function () {
        this.hideDeleteConfirmation();
        this.props.onModuleDelete(this.props.moduleData.moduleId);
    },

    renderArchiveConfirmation: function () {
        return <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                displayNoButton={true}
                                                                yesButtonText={S.getLocaleText("common.proceed")}
                                                                noButtonText={S.getLocaleText("common.cancelButton")}
                                                                onSubmit={this.onArchive}
                                                                onCancel={this.hideArchiveConfirmation}
                                                                messageText={S.getLocaleText("skillDetailedView.listing.modulearchiveConfirmation")}/>
    },

    renderNewDeleteConfirmation: function () {
        return (<SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.delete")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 onSubmit={this.onDeleteSubmit}
                                                                 onCancel={this.hideDeleteConfirmation}
                                                                 messageText={S.getLocaleText("skillDetailedView.listing.wantToDeleteModule")}/>);

    },

    hideDeleteConfirmation: function (e) {
        if (e) {
            e.nativeEvent.stopImmediatePropagation();
            e.preventDefault();
            e.stopPropagation();
        }
        this.setState({
            showDeleteConfirmation: false,
            showOverlay: false
        });
    },

    copySharableLink: function () {
        var me = this;
        if (this.moduleSharableLink) {
            copyToClipboard(this.moduleSharableLink);
            this.setState({
                displayTransientCopiedMessage: true
            }, function () {
                setTimeout(function () {
                    me.setState({
                        displayTransientCopiedMessage: false
                    });
                }, 4000);
            });
        }
    },

    getOptionsForClassRoomModule: function () {
        var optionsList = [];
        if (this.props.user.canAddClassroomModules()) {
            const isAuthor = this.props.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId);
            var canArchive = isAuthor || this.props.user.isSuperAdmin();
            if (this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
                optionsList.push(<li key="1" className="option-item list-group-item"
                                     onClick={this.navigateToModule}>{S.getLocaleText("common.edit")}</li>);
                if (isAuthor) {
                    optionsList.push(<li key="2" className="option-item list-group-item"
                        onClick={this.showDeleteConfirmation}>{S.getLocaleText("common.delete")}</li>);
                    }
            }
            if (this.props.moduleData.isClassRoomModulePublished() && canArchive) {
                optionsList.push(<li key="5" className="option-item list-group-item"
                                     onClick={this.showArchiveConfirmation}>{S.getLocaleText("skillDetailedView.listing.archiveText")}</li>);
            }
            optionsList.push(<li key="4" className="option-item list-group-item"
                                 onClick={this.onCloneModule}>{S.getLocaleText("skillDetailedView.listing.cloneText")}</li>);

            if (this.props.moduleData.isClassRoomModulePublished() && this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
                var publishedBatches = this.props.moduleData.moduleBatches.filter(function (batch) {
                    return batch.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED;
                });
                /*if (publishedBatches.length > 0 && this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
                    optionsList.push(<li key="5" className="option-item list-group-item"
                                         onClick={this.showNotifyOptions}>Invite</li>);
                }*/
                optionsList.push(<li key="6" className="option-item list-group-item"
                                     onClick={this.copySharableLink}>{S.getLocaleText("skillDetailedView.listing.shareText")}</li>);
            }
        }
        return (
            <ul className={"options-list list-group"} ref="optionsList">
                {optionsList}
            </ul>
        )
    },

    showNotifyOptions: function () {
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_NOTIFY, true);
        this.navigateToModule();
    },

    showArchiveConfirmation: function (e) {
        e.stopPropagation();
        this.refs.card.collapseOptions(e);
        this.setState({
            showArchiveConfirmation: true,
            showOverlay: true
        });
    },

    hideArchiveConfirmation: function () {
        this.setState({
            showArchiveConfirmation: false,
            showOverlay: false
        });
    },

    onArchive: function () {
        this.hideArchiveConfirmation();
        this.props.onModuleArchive(this.props.moduleData.moduleId);
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.refs.card.collapseOptions(e);
        this.setState({
            showDeleteConfirmation: true,
            showOverlay: true
        });
    },

    onMoveModule: function (e) {
        this.preventClick(e);
        this.refs.card.collapseOptions(e);
        this.displaySkillPicker();
    },

    onCloneModule: function (e) {
        this.preventClick(e);
        this.refs.card.collapseOptions(e);
        this.setState({
            moduleCloneOperation: true
        }, function () {
            this.displaySkillPicker();
        })
    },

    displaySkillPicker: function () {
        this.setState({showSkillPicker: true});
    },

    removeModuleMigrationMode: function () {
        this.setState({
            showSkillPicker: false,
            moduleCloneOperation: false
        });
    },

    hideDeleteModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        });
    },


    navigateToModule: function (e) {
        if (e) {
            e.stopPropagation();
        }
        if (this.props.selectable) {
            if (Skilltron.model.User.isLearner(this.props.userContext)) {
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleData.moduleId));
            } else {
                var param = {
                    skillId: this.props.skillId,
                    skillName: this.props.moduleData.skillName,
                    programId: this.props.moduleData.programId,
                    programName: this.props.moduleData.programName,
                    skillPermissions: this.props.user.skillPermissions,
                    programCategoryId: this.props.programCategoryId
                };
                var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(this.props.moduleData.skillId, this.props.moduleData.moduleId, meta));
            }
        }
    },

    checkAndDisplayModuleMigrationScreen: function () {
        if (this.state.showSkillPicker) {
            return (
                <div onClick={this.preventClick}>
                    <SkilltronUI.view.skilldetail.ModuleMigrationView
                        skillId={this.props.skillId}
                        user={this.props.user}
                        isCloningMode={this.state.moduleCloneOperation}
                        userContext={this.props.userContext}
                        onCancel={this.removeModuleMigrationMode}
                        onSuccess={this.removeCurrentModule}
                        moduleData={this.props.moduleData}/>
                </div>
            );
        }
        return "";
    },
    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },
    removeCurrentModule: function (moduleId, destinationSkill) {
        var me = this, destinationSkillId = destinationSkill.skillId;
        if (!this.state.moduleCloneOperation) {
            this.props.onModuleMoved(this.state.moduleData.moduleId);
        }
        else if (destinationSkillId === this.props.skillId) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.listing.clonerenamemessage").format(this.props.moduleData.name),
                okButtonClickHandler: function () {
                    me.openClonedModule(destinationSkill, moduleId);
                }
            })
        }
        this.removeModuleMigrationMode();
    },

    openClonedModule: function (skill, moduleId) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED, true);
        var param = {
            skillId: skill.skillId,
            skillName: skill.name,
            programId: skill.programId,
            programName: skill.programName,
            skillPermissions: this.props.user.skillPermissions
        };
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(skill.skillId, moduleId, meta));
    }
});
