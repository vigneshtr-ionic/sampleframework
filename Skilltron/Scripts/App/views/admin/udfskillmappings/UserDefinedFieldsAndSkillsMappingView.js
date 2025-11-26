Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserDefinedFieldsAndSkillsMappingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {},

    getDefaultProps: function () {
        return {};
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - User-defined Fields and Skill mapping list, 2 - UDF Skills mapping screen
            udfSkillsMappings: [],
            mappingToEdit: null,
            userDefinedFields: [],
            triggeringMapping: 0,
            triggeredMapping: 0
        };
    },

    componentDidMount: function () {
        var me = this;
        var getUDFSMappingsSummary = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getUDFSMappingsSummary"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var udfsMappingData = JSON.parse(data),
                    udfSkillsMappings = udfsMappingData.udfSkillsMappings.map(function (data) {
                        return new Skilltron.model.UserDefinedFieldsSkillsMappingEntity(data);
                    }),
                    userDefinedFields = udfsMappingData.userDefinedFields.map(function (data) {
                        return new Skilltron.model.UserDefinedField(data);
                    });
                if (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") {
                    userDefinedFields = me.reOrderUdfFields(userDefinedFields);
                }
                me.setState({
                    loadingState: udfSkillsMappings.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    udfSkillsMappings: udfSkillsMappings,
                    userDefinedFields: userDefinedFields
                });
            }
        });
        getUDFSMappingsSummary.submitRequest();
    },

    reOrderUdfFields: function (udfList) {
        var orderedUdfList = [];
        var mnmOrder = [7, 10, 9, 12, 2, 6, 3];
        mnmOrder.forEach(function (orderId) {
            udfList.forEach(function (udf) {
                if (udf.fieldId === orderId) {
                    orderedUdfList.push(udf);
                }
            });
        });
        return orderedUdfList;
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.udfAndSkillsMapping.fetchingMessage");
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", message, true);
    },

    showEmptyData: function () {
        var mappingToEdit = new Skilltron.model.UserDefinedFieldsSkillsMappingEntity();
        var listTypeFields = this.state.userDefinedFields.filter(function (field) {
            return field.fieldType === "List";
        });

        var emptyView = this.state.viewState === 2 ?
            <SkilltronUI.view.admin.UDFSkillsMappingManipulationScreen mappingToManipulate={mappingToEdit}
                                                                       userDefinedFields={listTypeFields}
                                                                       user={this.props.user}
                                                                       onUpdate={this.saveUDFSMapping}
                                                                       onCancel={this.backToListing}/>
            : <SkilltronUI.util.EmptyDataView iconCls="icon-user"
                                              displayAddBtn={true}
                                              btnCls="add-default"
                                              btnLabel={S.getLocaleText("admin.udfAndSkillsMapping.mappingList.addNewMapping")}
                                              onAdd={this.displayMappingManipulationScreen}
                                              displayMsg={this.getFormHeading()}/>;

        return (
            <div
                className={"col-xs-12 {0} data-input-form user-admin-section".format(this.state.viewState === 1 ? 'col-lg-offset-1 col-lg-10' : '')}>
                {emptyView}
            </div>);
    },

    showData: function () {
        var toRender, me = this;

        if (this.state.viewState === 2) {
            var listTypeFields = this.state.userDefinedFields.filter(function (field) {
                return field.fieldType === "List";
            });
            var mappingToManipulate = this.state.mappingToEdit.mappingId !== 0 ? this.state.mappingToEdit :
                new Skilltron.model.UserDefinedFieldsSkillsMappingEntity();
            toRender = (<div className="col-xs-12 data-input-form user-admin-section">
                <SkilltronUI.view.admin.UDFSkillsMappingManipulationScreen mappingToManipulate={mappingToManipulate}
                                                                           userDefinedFields={listTypeFields}
                                                                           onUpdate={this.saveUDFSMapping}
                                                                           user={this.props.user}
                                                                           onCancel={this.backToListing}/>
            </div>);
        } else {
            var columns = [
                {
                    key: "mappingId",
                    renderer: function (data) {
                        if (data.qualifyingFields.length > 0) {
                            var toRender = data.qualifyingFields.map(function (field, index) {
                                var fieldValues = field.getListItemValueObjects().map(function (listItemValueObject) {
                                    return listItemValueObject.listItemValue;
                                });
                                var criteriaNotLast = data.qualifyingFields.length !== 1 && index !== data.qualifyingFields.length - 1;
                                return (<div className='criteria-ctr'>
                                    <span className='bold-text'>{"{0}".format(field.fieldName)}</span>
                                    {": {0}".format(fieldValues.join(", "))}
                                </div>);
                            });
                            return toRender;
                        } else {
                            return "";
                        }
                    },
                    name: S.getLocaleText("admin.udfAndSkillsMapping.mappingList.criteriaHeading"),
                    cls: "col-xs-3 break-long-text criteria-cell-ctr",
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "defaultSkillNames",
                    renderer: function (data) {
                        if (data.defaultSkills.length > 0) {
                            var names = data.defaultSkills.map(function (skill) {
                                var programName = skill.programName ? ` (${skill.programName.toUpperCase()})` : "";
                                // return "{0} ({1} {2})".format(skill.name , skill.userCount, S.getLocaleText('common.learners'));
                                return (
                                    <div className="default-skill-element">
                                        <span className="skill-name">{skill.name}{programName}</span>
                                        {skill.userCount ?
                                            skill.userCount === data.userCount ? "" : "[{1} {2}]"
                                                .format(skill.userCount, S.getLocaleText('common.learners'))
                                            : ""}
                                    </div>
                                );
                            });
                            return names;
                        } else {
                            return "";
                        }
                    },
                    name: S.getLocaleText("admin.udfAndSkillsMapping.mappingList.defaultSkillsHeading"),
                    cls: "col-xs-4 break-long-text",
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "userCount",
                    renderer: function (data) {
                        return data.userCount > 0 ? data.userCount : "-";
                    },
                    name: S.getLocaleText("common.multipleUsers"),
                    cls: "col-xs-1 text-center",
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "",
                    renderer: function (data) {
                        if (data.userCount === 0) {
                            return '-';
                        }
                        var showAllUsersMappedMsg = true;
                        data.defaultSkills.forEach(function (skillData) {
                            if (skillData.userCount !== data.userCount) {
                                showAllUsersMappedMsg = false;
                            }
                        });
                        var disableTriggerCls = (data.defaultSkills.length === 0) ? "disable-trigger" : "";
                        var allUsersMappedMsg = showAllUsersMappedMsg ?
                            <div className="all-users-mapped-message">
                                {S.getLocaleText("admin.udfAndSkillsMapping.mappingList.allLearnersMappedText").format(data.userCount)}
                            </div> : null;

                        var toRender;
                        if (me.state.triggeredMapping === data.mappingId) {
                            toRender = (
                                <div className="trigger-mapping-text">
                                    {S.getLocaleText("admin.udfAndSkillsMapping.mappingList.mappingInProgress").format(data.userCount)}
                                </div>);
                        } else {
                            if (me.state.triggeringMapping === data.mappingId) {
                                toRender = <div className="animated-spinner-2"/>;
                            } else {
                                toRender = [
                                    allUsersMappedMsg,
                                    <span className={"trigger-mapping-text clickable " + disableTriggerCls}
                                          onClick={me.displayTriggerMappingAlert.bind(null, data)}>
                                        {S.getLocaleText("admin.udfAndSkillsMapping.mappingList.triggerMappingBtn")}
                                    </span>]
                            }
                        }
                        return toRender;
                    },
                    name: "",
                    cls: "col-xs-2 text-center half-string-column",
                    type: Skilltron.model.ColumnType.STRING
                }
            ];

            toRender = (
                <div className="col-xs-12 col-lg-offset-1 col-lg-10 data-input-form udfskills-mapping-ctr"
                     key={this.state.udfSkillsMappings.length}>
                    <SkilltronUI.util.SearchWidget nonSelectable={true}
                                                   title={this.getFormHeading()}
                                                   identifierColumn="mappingId"
                                                   rowsData={this.state.udfSkillsMappings}
                                                   columns={columns}
                                                   ctrCls="udfskills-mapping-listing"
                                                   editable={true}
                                                   onEdit={this.editMapping}
                                                   searchable={false}
                                                   deletable={true}
                                                   onDelete={this.removeUDFSkill}
                                                   hideBottomButtons={true}/>
                    <div className="udfskills-mapping-btn-ctr">
                        <AppButton buttonIconCls="icon-add2" buttonLabel={S.getLocaleText("admin.udfAndSkillsMapping.mappingList.addNewMapping")}
                                   clickHandler={this.displayMappingManipulationScreen}/>
                    </div>
                </div>
            );
        }

        return toRender;
    },

    displayTriggerMappingAlert: function (data) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.UserConfirmationAlert ctrCls={"add-team-alert user-confirm-box-large"}
                                                                  noButtonText={S.getLocaleText("admin.udfAndSkillsMapping.mappingList.triggerMappingConfirmationNoBtnText")}
                                                                  yesButtonText={S.getLocaleText("admin.udfAndSkillsMapping.mappingList.triggerMappingConfirmationYesBtnText")}
                                                                  onSubmit={this.triggerMapping.bind(this, data, false)}
                                                                  onCancel={this.triggerMapping.bind(this, data, true)}
                                                                  displayAbortButton={true}
                                                                  onAbort={function () {
                                                                      Skilltron.app.AppHelper.hideUserAlert();
                                                                  }}
                                                                  abortButtonText={S.getLocaleText("common.cancelButton")}
                                                                  messageText={S.getLocaleText("admin.udfAndSkillsMapping.mappingList.triggerMappingConfirmationMessage")}/>)
        });
    },

    triggerMapping: function (data, assignPushModulesToAllLearners) {
        Skilltron.app.AppHelper.hideUserAlert();
        var me = this;
        this.setState({
            triggeringMapping: data.mappingId
        });

        var triggerSkillMappingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/skill/triggerSkillMappingForUsers?mappingId={0}&assignPushModulesToAllLearners={1}"
                    .format(data.mappingId, assignPushModulesToAllLearners === false ? "false" : "true" )),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var allMappings = me.state.udfSkillsMappings;
                allMappings.forEach(function (mapping) {
                    if (mapping.mappingId === data.mappingId) {
                        mapping.defaultSkills.forEach(function (skillData) {
                            skillData.userCount = data.userCount;
                        });
                    }
                });
                me.setState({
                    triggeringMapping: 0,
                    udfSkillsMappings: allMappings
                });
                me.showTriggeredMessage(data.mappingId);
            }
        });
        triggerSkillMappingOperation.submitRequest();
    },

    showTriggeredMessage: function (mappingId) {
        var me = this;
        this.setState({
            triggeredMapping: mappingId
        });
        setTimeout(function () {
            me.setState({
                triggeredMapping: 0
            });
        }, 4000);
    },

    displayMappingManipulationScreen: function () {
        var listTypeFields = this.state.userDefinedFields.filter(function (field) {
            return field.fieldType === "List";
        });
        if (listTypeFields.length === 0) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("admin.udfAndSkillsMapping.mappingList.noListTypeFieldsMsg")
            });
        } else {
            this.setState({
                mappingToEdit: new Skilltron.model.UserDefinedFieldsSkillsMappingEntity(),
                viewState: 2
            });
        }
    },

    editMapping: function (mappingToEdit) {
        this.setState({
            mappingToEdit: mappingToEdit,
            viewState: 2
        });
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            mappingToEdit: null
        });
    },

    saveUDFSMapping: function (fieldDataToSave) {
        var maskingText = S.getLocaleText("admin.udfAndSkillsMapping.mappingList.maskText");
        Skilltron.app.AppHelper.showLoadingMask({text: maskingText});

        var me = this;
        var saveUDFSMappingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveUDFSMapping"),
            parameterString: JSON.stringify(fieldDataToSave),
            callback: function (result) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var mappingId = JSON.parse(result);
                fieldDataToSave.mappingId = mappingId;
                me.updateMappingDataLocally(fieldDataToSave);
            }
        });
        saveUDFSMappingOperation.submitRequest();
    },

    // It adds the new or edited field data to UI render list
    updateMappingDataLocally: function (dataToUpdate) {
        var udfSkillsMappings = this.state.udfSkillsMappings;
        var existingField = udfSkillsMappings.find(function (mapping) {
            return mapping.mappingId === dataToUpdate.mappingId;
        });
        if (!existingField) {
            udfSkillsMappings.push(new Skilltron.model.UserDefinedFieldsSkillsMappingEntity(dataToUpdate));
        } else {
            existingField.defaultSkills = dataToUpdate.defaultSkills;
            existingField.qualifyingFields = dataToUpdate.qualifyingFields;
        }

        this.setState({
            viewState: 1,
            udfSkillsMappings: udfSkillsMappings,
            mappingToEdit: null,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    getFormHeading: function () {
        return S.getLocaleText("admin.udfAndSkillsMapping.mappingList.formTitle");
    },

    removeUDFSkill: function (toRemoveRow) {
        var me = this;
        var removeSkillMappingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/deleteUDFSMapping/{0}"
                .format(toRemoveRow.mappingId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.state.udfSkillsMappings.findAndRemove(function (item) {
                    return (item.mappingId === toRemoveRow.mappingId);
                });
                me.setState({udfSkillsMappings: me.state.udfSkillsMappings});
            }
        });
        removeSkillMappingOperation.submitRequest();

    }

});
