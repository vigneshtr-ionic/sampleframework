import AppHelper from '../../../AppHelper';
import FloatingMessageBox from '../../../components/FloatingMessageBox';
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
SkilltronUI.view.admin.UserDefinedFieldsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return ({});
    },

    getInitialState: function () {
        return ({
            userDefinedFields: [],      //  Fetched user defined Fields will be stored here.
            isEditView: false,          //  Switch between List Fields and Edit Fields Views.
            selectedField: null,
            leaderBoardConfig: [],
            applicationSettings: this.props.user.applicationSettings,
            showToastMsg: false,
            toastMessageText: '',
            canUpdateLeaderboardConfig: true
        });
    },

    componentDidMount: function () {
        var me = this;
        var LeaderboardConfig = this.props.user.getLeaderboardConfiguration();
        let toIncludeSensitiveFields = this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS) ?? false;
        var getUserDefinedFields = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/admin/getUserDefinedFieldsSummary?toIncludeSensitiveFields=${toIncludeSensitiveFields}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var userDefinedFieldsData = JSON.parse(data);

                LeaderboardConfig.leaderboardFields = userDefinedFieldsData.map(function(field){
                    var config = LeaderboardConfig.leaderboardFields.filter(function(configData){
                        return configData.fieldId === field.fieldId;
                    });
                    return({
                        fieldId: field.fieldId,
                        displayed: config.length === 0 ? false : config[0].displayed,
                        defaultToUserValue: config.length === 0 ? false : config[0].defaultToUserValue
                    });
                });

                userDefinedFieldsData.forEach(function (data) {
                    data.disableShowMoreButton = data.isSystemDefined === true
                });

                me.setState({
                    loadingState: userDefinedFieldsData.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    userDefinedFields: userDefinedFieldsData,
                    isEditView: false,
                    leaderBoardConfig: LeaderboardConfig
                });
            }
        });
        getUserDefinedFields.submitRequest(); // Add already defined fields to state.userDefinedFields
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section",
            S.getLocaleText("admin.userDefinedFields.fetchingMessage"), true);   // For DataFetchAndDisplayMixin
    },

    showEmptyData: function () {
        return (
            <div className="user-defined-field-container">
                {(!this.state.isEditView) ?
                    <SkilltronUI.util.EmptyDataView iconCls="icon-user-defined-fields"
                                                    displayAddBtn={true}
                                                    displayMsg={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.formTitle")}
                                                    onAdd={this.proceedToUserDefinedFieldCreation}
                                                    btnIconCls="icon-add2" />
                    :   <SkilltronUI.view.admin.userDefinedFieldCreation currentUserDefinedFields={this.state.userDefinedFields}
                                                                         userDefinedField={this.state.selectedField}
                                                                         onCancel={this.cancelEditScreen}
                                                                         onSave={this.saveNewUserDefinedField}
                                                                         userPermissions={this.props.user.productPermissions} />
                }
            </div>
        );
    },

    showUserAlert: function(message){
        let me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={message}
                    displayNoButton={false}
                    yesButtonText={S.getLocaleText("common.okayButton")}
                    onSubmit={()=>Skilltron.app.AppHelper.hideUserAlert()}/>
            </SkilltronUI.util.LocalizedOverlay>
        })
    },

    showData: function () {
        return(
            <div className="user-defined-field-container">
                {(!this.state.isEditView) ?
                    this.renderUserDefinedFieldsListing() :
                    <SkilltronUI.view.admin.userDefinedFieldCreation currentUserDefinedFields={this.state.userDefinedFields}
                                                                     userDefinedField={this.state.selectedField}
                                                                     onCancel={this.cancelEditScreen}
                                                                     onListItemEdit={this.state.selectedField !== null ? this.updateListItems : Utils.emptyFn}
                                                                     onSave={this.saveNewUserDefinedField} 
                                                                     userPermissions={this.props.user.productPermissions}
                                                                     />
                }
            </div>
        );
    },

    renderUserDefinedFieldsListing: function(){
        var me = this;
        var columns = [
            {
                key: "fieldName",
                name: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.fieldNameColumnHeading"),
                cls: "col-xs-3 break-long-text half-string-column",
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return <div className='udf-field-name'>
                            <div>{data?.fieldName}</div>
                            {data.isSensitive && <div className='udf-sensitive-icon'><AppIcon iconCls={'icon-eye'} ctrCls={'eye-icon'}/></div>}
                        </div>
                }
            },
            {
                key: "values",
                renderer: function (data) {
                    var values = [];

                    if (data.values.length > 0) {
                        for (var i = 0; i < 3; i++) {
                            if (data.values[i]) {
                                values[i] = data.values[i];
                            }
                        }
                        return values.join(", ");
                    } else {
                        return <span className="no-data">{S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.noItems")}</span>;
                    }
                },
                name: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.topThreeValuesColumnHeading"),
                cls: "col-xs-2 break-long-text",
                type: Skilltron.model.ColumnType.STRING,
                sortable: false
            },
            {
                key: "leaderboardConfig",
                renderer: function(data){
                    return me.renderConfigColumnElements(data);
                },
                name: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.leaderboardConfigColumnHeading"),
                cls: "col-xs-3",
                sortable: false
            },
            {
                key: "fieldType",
                renderer: function(data){
                    return (data.fieldType.toLocaleLowerCase() === Skilltron.model.UserDefinedField.FieldTypes.STRING.toLocaleLowerCase()) ?
                        S.getLocaleText("admin.userDefinedFields.fieldTypes.string").toUpperCase() :
                        S.getLocaleText("admin.userDefinedFields.fieldTypes.list").toUpperCase()
                },
                name: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.fieldType"),
                cls: "col-xs-2 break-long-text half-string-column",
                type: Skilltron.model.ColumnType.STRING,
                sortable: false
            }
        ];

        const piiMessageDetails = AppHelper.getPIIFloatingMessageDetails();
        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();

        return(
            <div className={isPrivacyControlEnabled ? "user-defined-list pii-message": "user-defined-list"} key={"listing-widget-" + this.state.userDefinedFields.length}>
                {isPrivacyControlEnabled && <FloatingMessageBox
                    ctrCls="pii-message-udf"
                    type = "info"
                    messageTitle={piiMessageDetails.messageTitle}
                    message={piiMessageDetails.message}
                    includeDefinition={true}
                    definitionTitle={piiMessageDetails.definitionTitle}
                    definition={piiMessageDetails.definition}
                />}
                <SkilltronUI.util.SearchWidget nonSelectable={true}
                                               title={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.formTitle")}
                                               identifierColumn="fieldId"
                                               rowsData={this.state.userDefinedFields}
                                               columns={columns}
                                               ctrCls=""
                                               editable={true}
                                               onEdit={this.editUserDefinedField}
                                               searchable={false}
                                               deletable={true}
                                               onDelete={this.deleteUserDefinedField}
                                               hideBottomButtons={true} />
                <div className={"toast-msg {0}".format(this.state.showToastMsg ? 'active' : '')}>{this.state.toastMessageText}</div>
                <div className="button-container text-center user-form-button-container">
                    <AppButton buttonCls="action" buttonIconCls="icon-add" buttonLabel="common.createButton"
                               clickHandler={this.proceedToUserDefinedFieldCreation} />
                </div>
            </div>
        );
    },

    renderConfigColumnElements: function(fieldData){
        var currentField = this.state.leaderBoardConfig.leaderboardFields.find(function(field){
            return field.fieldId === fieldData.fieldId
        });

        var leaderBoardFilterCount = 0;

        this.state.leaderBoardConfig.leaderboardFields.forEach(function(config){
            if(config.displayed){
                leaderBoardFilterCount++;
            }
        });
        var disableUpdateAvailableLeaderBoard = fieldData.fieldType === "String", disableUpdateDefaultLeaderBoard = fieldData.fieldType === "String";
        if (fieldData.fieldType === "List"){
            disableUpdateAvailableLeaderBoard = currentField.displayed ? false : (!this.state.canUpdateLeaderboardConfig || leaderBoardFilterCount >= 3);
            disableUpdateDefaultLeaderBoard = !this.state.canUpdateLeaderboardConfig;
        }
        return (
            <div className="udf-leaderboard-config-options-ctr">
                <SkilltronUI.view.admin.LeaderBoardMetadataOptionManipulator ctrCls="hidden-xs mandatory-manipulator"
                                                                             isOptionAllowed={currentField && currentField.displayed}
                                                                             fieldParam={'displayed'}
                                                                             leaderboardConfig={this.state.leaderBoardConfig}
                                                                             fieldData={fieldData}
                                                                             isUpdatingDisabled={fieldData.isSensitive? true: disableUpdateAvailableLeaderBoard}
                                                                             userMessage={fieldData.fieldType === "String" ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.metaOptionMessageForString") : ""}
                                                                             onSaving={this.toggleUpdationOfLeaderboardConfig}
                                                                             maxAllowedEntries = {3}
                                                                             optionText={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.leaderBoardFilterMsg")}
                                                                             onSaveComplete={this.onApplicationSettingsUpdate}
                                                                             applicationSettings={this.state.applicationSettings}/>
                <SkilltronUI.view.admin.LeaderBoardMetadataOptionManipulator ctrCls="hidden-xs mandatory-manipulator"
                                                                             isOptionAllowed={currentField && currentField.defaultToUserValue}
                                                                             fieldParam={'defaultToUserValue'}
                                                                             leaderboardConfig={this.state.leaderBoardConfig}
                                                                             fieldData={fieldData}
                                                                             isUpdatingDisabled={fieldData.isSensitive? true: disableUpdateAvailableLeaderBoard}
                                                                             userMessage={fieldData.fieldType === "String" ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.metaOptionMessageForString") : ""}
                                                                             onSaving={this.toggleUpdationOfLeaderboardConfig}
                                                                             maxAllowedEntries = {0}
                                                                             optionText={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.defaultToUserMsg").format(fieldData.fieldName)}
                                                                             onSaveComplete={this.onApplicationSettingsUpdate}
                                                                             applicationSettings={this.state.applicationSettings}/>
            </div>);
    },

    toggleUpdationOfLeaderboardConfig: function(){
        this.setState({
            canUpdateLeaderboardConfig: !this.state.canUpdateLeaderboardConfig
        });
    },

    onApplicationSettingsUpdate: function(success , data, updatedLeaderboardConfig){
        var me = this;
        if(!success){
            this.setState({
                showToastMsg : true,
                toastMessageText : S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.maxAllowedEntryMsg").format(data)
            }, function () {
                setTimeout(function () {
                    me.setState({
                        showToastMsg : false
                    });
                }, 1500);
            });
        }else{
            this.toggleUpdationOfLeaderboardConfig();
            this.setState({
                applicationSettings: data,
                leaderBoardConfig: updatedLeaderboardConfig
            });
            this.props.user.setUserApplicationSettings(data);
        }
    },

    proceedToUserDefinedFieldCreation: function(){
        this.setState({
            selectedField: new Skilltron.model.UserDefinedField({isMandatory: false}),
            isEditView: true
        });
    },

    updateListItems: function(items){
        var currentFields = this.state.userDefinedFields
        currentFields.forEach(function(field){
            if(field.fieldId === this.state.selectedField.fieldId){
                field.allowedValues = items;
            }
        }, this);
        this.setState({
            userDefinedFields : currentFields
        });
    },

    saveNewUserDefinedField: function (fieldDataToSave){
        var fieldDataMirror = JSON.parse(JSON.stringify(fieldDataToSave))
        var maskingText = fieldDataToSave.isNew() ?
            S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.maskText") :
            S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.updateInProgressText");
        Skilltron.app.AppHelper.showLoadingMask({text: maskingText});

        var newUserDefinedFields = [].concat(this.state.userDefinedFields);
        var fieldNames = this.state.userDefinedFields.map(function (field) {
            return fieldDataMirror.fieldId === field.fieldId ? fieldDataMirror.fieldName : field.fieldName;
        });
        if (!fieldDataMirror.fieldId) { // New field
            fieldNames.push(fieldDataMirror.fieldName);
            fieldDataMirror.allowedValues.forEach(function (listItem) {
                listItem.listItemId = 0;
            });
        }
        var userSearchWidgetConfigString = Skilltron.model.UserDefinedField.constructUserSearchWidgetConfig(fieldNames);
        fieldDataMirror.updatedUserSearchWidgetConfig = JSON.stringify(userSearchWidgetConfigString);

        var me = this;
        var saveUserField = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveUserDefinedField"),
            parameterString: JSON.stringify(fieldDataMirror),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var updatedFieldInfo = JSON.parse(data);
                Skilltron.model.User.setUserSearchWidgetConfig(fieldDataToSave.updatedUserSearchWidgetConfig);
                Skilltron.app.StaticDataHelper.clearCacheForUDFFieldsMetaData();
                if (fieldDataToSave.fieldId === 0) {
                    fieldDataToSave.fieldId = updatedFieldInfo.fieldId;
                    fieldDataToSave.allowedValues.forEach(function (allowedValue, i) { // Set newly generated listitemids
                        allowedValue.setListItemId(updatedFieldInfo.allowedValues[i].listItemId);
                    });
                    newUserDefinedFields.push(fieldDataToSave);
                } else{
                    var replaceAt = newUserDefinedFields.findIndex(function(field){
                        return field.fieldId === fieldDataToSave.fieldId
                    }, this);
                    newUserDefinedFields[replaceAt] = fieldDataToSave;

                    if (updatedFieldInfo.allowedValues && updatedFieldInfo.allowedValues.length > 0) {
                        fieldDataToSave.allowedValues = [];
                        updatedFieldInfo.allowedValues.forEach(function (allowedValue, i) { // Set newly generated listitemids
                            fieldDataToSave.allowedValues.push(allowedValue);
                        });
                    }
                }
                var leaderBoardConfig = me.state.leaderBoardConfig;
                leaderBoardConfig.leaderboardFields.push({
                    fieldId : fieldDataToSave.fieldId,
                    displayed : false,
                    defaultToUserValue : false
                })
                me.setState({
                    selectedField: null,
                    isEditView: false,
                    userDefinedFields: newUserDefinedFields,
                    leaderBoardConfig: leaderBoardConfig
                });
            }
        });
        saveUserField.submitRequest({
            scope: this,
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText || "{}");
                if (response?.errorCode === Skilltron.model.AppViewTypes.AdminSkillConfiguration.MAPPED_WITH_KPI) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.mappedWithKpi")
                    });
                }
                else if(response?.errorCode === "ACCESS_DENIED_MANAGE_USER_DEFINED_FIELDS"){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")
                    });
                }

            }
        });

    },

    cancelEditScreen: function(updatedField) {
        this.setState({
            selectedField: null,
            isEditView: false,
        });
    },

    editUserDefinedField: function(fieldToEdit){
        var selectedFieldToEdit = new Skilltron.model.UserDefinedField(fieldToEdit);
        this.setState({
            selectedField: selectedFieldToEdit,
            isEditView: true
        });
    },

    deleteUserDefinedField: function(fieldToDelete, onDeleteFailed){
        var me = this;
        var fieldNames = [];
        var deleteFieldRequest = { fieldId: fieldToDelete.fieldId };
        this.state.userDefinedFields.forEach(function (field) {
            if (field.fieldId !== fieldToDelete.fieldId) {
                fieldNames.push(field.fieldName);
            }
        });
        var userSearchWidgetConfigString = Skilltron.model.UserDefinedField.constructUserSearchWidgetConfig(fieldNames);
        deleteFieldRequest.updatedUserSearchWidgetConfig = JSON.stringify(userSearchWidgetConfigString);

        var deleteFieldOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/deleteUserDefinedField"),
            parameterString: JSON.stringify(deleteFieldRequest),
            callback: function (response) {
                var result = JSON.parse(response);
                if (result) {
                    // Find the deleted role from me.state.rolesAndPermissionsList and remove it
                    var fields = me.state.userDefinedFields;
                    var removedItem = fields.findAndRemove(function (field) {
                        return field.fieldId === fieldToDelete.fieldId;
                    });

                    if (removedItem) {
                        Skilltron.model.User.setUserSearchWidgetConfig(deleteFieldRequest.updatedUserSearchWidgetConfig);
                        me.setState({
                            userDefinedFields: fields
                        });
                    }
                    Skilltron.app.StaticDataHelper.clearCacheForUDFFieldsMetaData();
                }
            }
        });
        deleteFieldOperation.submitRequest({
            scope: this,
            errorHandler: function (status, statusText, responseText) {
                let result = JSON.parse(responseText);
                let message = '';
                if(result.errorCode===Skilltron.model.AppViewTypes.AdminSkillConfiguration.DELETION_NOT_ALLOWED)
                    message = S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.udfWithSkillMappingDeletionAlert");
                else if(result.errorCode===Skilltron.model.AppViewTypes.AdminSkillConfiguration.MAPPED_WITH_KPI)
                    message = S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.udfWithKPIMappingDeletionAlert");
                else if(result.errorCode===Skilltron.model.AppViewTypes.AdminSkillConfiguration.MAPPED_WITH_CONTENT_PERMISSION)
                    message = S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.udfWithContentPermissionDeletionAlert");
                else if(result.errorCode==="ACCESS_DENIED_MANAGE_USER_DEFINED_FIELDS")
                    message = S.getLocaleText("common.accessDeniedErrorMessage");
                if(message)
                    me.showUserAlert(message);
                onDeleteFailed(result.exceptionMessage);
            }
        });
    },
});
