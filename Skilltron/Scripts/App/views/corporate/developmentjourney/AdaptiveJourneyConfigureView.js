Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneyConfigureView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object.isRequired,
        onJourneySave: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onJourneySave: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var journeyMirror = this.props.journeyData;
        journeyMirror.journeyName = journeyMirror.name;
        journeyMirror.journeyDescription = journeyMirror.description;
        journeyMirror.journeyDays = journeyMirror.durationDays;
        return {
            udfSkillsMappings: [],
            defaultSkillMapping: null,
            journeyData: new Skilltron.model.Journey(JSON.parse(JSON.stringify(journeyMirror))),
            showUserSelectionScreen: false,
            userList:[],
            selectedUserList:[]
        }
    },

    componentDidMount: function () {
        this.getSkillMappings();
    },

    showData: function () {
        var saveDeleteButtons = (
            <div className="button-container save-container">
                <AppButton
                    buttonLabel="common.saveButton"
                    disabled={this.checkIfButtonDisabled()}
                    buttonIconCls="icon-save"
                    clickHandler={this.saveJourneyDefinition}
                    buttonCls="action "/>
            </div>
        );

        var optionRenderer = function (dropdownItem) {
            var skillMappingRules = [];
            dropdownItem.qualifyingFields.forEach(function (item) {
                var allowedValues = [];
                item.values.forEach(function (val) {
                    var currentVal = item.allowedValues.find(function (a) {
                        return a.listItemId == val;
                    })
                    if(currentVal) {
                        allowedValues.push(currentVal.listItemValue)
                    }
                })
                skillMappingRules.push(<div className={"skill-rule-item"}>
                    <div className={"skill-rule-type"}>
                        {"{0}:".format(item.fieldName)}
                    </div>
                    <div className={"skill-rule-values"}>
                        {allowedValues.join(',')}
                    </div>
                </div>)
            })
            return (
                <div className={"journey-item-display "}>
                    {skillMappingRules}
                </div>);
        };

        var displayRenderer = function (dropdownItem) {
            var skillMappingRules = [];
            dropdownItem.qualifyingFields.forEach(function (item) {
                var allowedValues = [];
                item.values.forEach(function (val) {
                    var currentVal = item.allowedValues.find(function (a) {
                        return a.listItemId == val;
                    })
                    if(currentVal) {
                        allowedValues.push(currentVal.listItemValue)
                    }
                })
                skillMappingRules.push(<div className={"skill-rule-item"}>
                    <div className={"skill-rule-type"}>
                        {item.fieldName} :
                    </div>
                    <div className={"skill-rule-values"}>
                        {allowedValues.join(',')}
                    </div>
                </div>)
            })
            return (
                <div className={"journey-item-display "}>
                    {skillMappingRules}
                    {/*                    <div className="journey-mapping-hover">
                        <div className="journey-item">
                            {skillMappingRules}
                        </div>
                    </div>*/}
                </div>);
        };

        return  <div className={"journey-configure-view"}>
            <Scrollbars className="module-exploration-recommendation-listing">
                <div className={"skill-mappings-ctr"}>
                    <div className={"skill-mappings-header header"}>
                        {S.getLocaleText("skillDetailedView.journey.configure.skillMappingHeader")}
                    </div>
                    <div className={"skill-mapping-rule-ctr"}>
                        <div className={"skill-mapping-rule-header"}>
                            {S.getLocaleText("skillDetailedView.journey.configure.defaultMapping")}
                        </div>
                        <div className={"skill-mapping-rule-selector"}>
                            <SelectControl className="type-selector"
                                           clearable={true}
                                           searchable={true}
                                           disabled={this.state.journeyData.isPublished}
                                           optionRenderer={optionRenderer}
                                           valueRenderer={displayRenderer}
                                           filterOption={this.filterContent}
                                           onChange={this.setDefaultSkillMapping}
                                           value={this.state.defaultSkillMapping}
                                           options={this.state.udfSkillsMappings}/>
                        </div>
                    </div>
                </div>
                {this.state.defaultSkillMapping?
                    <div className={"skill-mapping-users-ctr"}>
                        <SkilltronUI.util.RadioGroup className="skill-mapping-users-radio-group" onChange={this.setUserType} value={this.state.journeyData.isAllUsersSelected} options={this.getOptionsForUserSelection()} />
                    </div> : "" }
                <div className={"journey-assignment-settings-ctr"}>
                    {this.renderModuleSettings()}
                </div>
                {saveDeleteButtons}
                {this.renderUserSelectionSCreen()}
            </Scrollbars>
        </div>
    },

    filterContent: function (obj, input) {
        var qualifyingFields = obj.qualifyingFields;
        isToReturn = false;
        qualifyingFields.forEach(function (item) {
            if(item.fieldName.toLowerCase().search(input.toLowerCase()) !== -1) {
                isToReturn = true;
            }
            if(!isToReturn) {
                var selectedValues  = item.allowedValues.filter(function (val) {
                    return item.values.includes(val.listItemId+"");
                });
                selectedValues.forEach(function (val) {
                    if(val.listItemValue.toLowerCase().search(input.toLowerCase()) !== -1) {
                        isToReturn = true;
                    }
                })
            }
        });

        return isToReturn
    },

    checkIfButtonDisabled: function () {
        return !(this.state.journeyData.defaultSkillMappingId && (this.state.journeyData.isAllUsersSelected || this.state.selectedUserList.length > 0))
    },

    getOptionsForUserSelection: function () {
        return [
            {
                value: true,
                label: S.getLocaleText("skillDetailedView.journey.configure.selectAllUsers")
            },
            {
                value: false,
                label: S.getLocaleText("skillDetailedView.journey.configure.chooseUsers"),
                content: (
                    <div className={"user-selection-ctr"}>
                        <AppButton
                            buttonLabel={S.getLocaleText("skillDetailedView.journey.configure.selectUsers")}
                            disabled={this.state.journeyData.isAllUsersSelected}
                            buttonCls="action "
                            clickHandler={this.getUsersUnderMapping}/>
                        {this.getProfileImagesOfFirstThree(this.state.selectedUserList)}
                    </div>)
            }]
    },

    setUserType: function (userListType) {
        var journey = this.state.journeyData;
        journey.isAllUsersSelected = userListType.value;
        this.setState({
            journeyData:journey,
            selectedUserList: journey.isAllUsersSelected ? [] :  this.state.selectedUserList
        })
    },

    setDefaultSkillMapping: function (defaultSkillMapping) {
        var journey = this.state.journeyData;
        journey.isAllUsersSelected = true;
        journey.defaultSkillMappingId = defaultSkillMapping.mappingId
        this.setState({
            journeyData: journey,
            defaultSkillMapping: defaultSkillMapping,
            userList:[],
            selectedUserList:[]
        })
    },

    showEmptyData: function () {
        return   <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                                 displayMsg={S.getLocaleText("skillDetailedView.journey.configure.emptyMsg")}/>;
    },

    showFetchingMessage: function () {
        var loadingMsg = S.getLocaleText("skillDetailedView.journey.configure.fetchingMsg")
        return this.getCenteredMessageDisplay("development-journey-container text-center",
            loadingMsg, true);
    },

    getSkillMappings: function () {
        var me = this;
        var getUDFSMappingsSummary = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getUDFSMappingsSummary"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var udfsMappingData = JSON.parse(data),
                    udfSkillsMappings = udfsMappingData.udfSkillsMappings.map(function (data) {
                        return new Skilltron.model.UserDefinedFieldsSkillsMappingEntity(data);
                    })

                udfSkillsMappings = udfSkillsMappings.filter(function (item) {
                    return item.qualifyingFields.length > 0
                })
                var defaultSkillMapping =  udfSkillsMappings.find(function (item) {
                    return item.mappingId === me.state.journeyData.defaultSkillMappingId
                })
                if(udfSkillsMappings.length > 0 && me.state.journeyData.isAllUsersSelected === false) {
                    me.getJourneyUsers();
                    me.setState({
                        defaultSkillMapping: defaultSkillMapping,
                        udfSkillsMappings: udfSkillsMappings
                    });
                } else {
                    me.setState({
                        loadingState: udfSkillsMappings.length === 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        defaultSkillMapping: defaultSkillMapping,
                        udfSkillsMappings: udfSkillsMappings
                    });
                }
            }
        });
        getUDFSMappingsSummary.submitRequest();
    },

    getJourneyUsers: function () {
        var param ={
            fetchCount: 100000,
            offset: 0,
            timezoneOffsetInMins : new Date().getTimezoneOffset(),
            journeyId : this.props.journeyData.journeyId,
            includeInActiveUsers: true
        };
        var me = this;
        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getJourneyUsers"),
            parameterString: JSON.stringify(param),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (responseText) {
                var userList = JSON.parse(responseText);
                userList.forEach(function (item) {
                    item.userFullName = item.userName;
                    item.userId = item.dbId;
                })
                me.setState({
                    loadingState: (userList.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    selectedUserList: userList
                });
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    renderModuleSettings: function () {
        var toReturn = "";
        var  readOnlyCls = "";


        if (!this.state.journeyData.canEditJourney()) {
            readOnlyCls = "readonly";
        }
        toReturn = <div className={"assignment-settings checkbox-data " + readOnlyCls}>
            <div className={"assignment-heading"}>
                {S.getLocaleText("skillDetailedView.journey.configure.additionalSettings")}
            </div>
            <div className={"setting-container"}>
                <div className={"setting-row"}>
                    <div className={"batch-option col-xs-6 checkbox-view"}>
                        <SkilltronUI.util.Checkbox         checked={this.state.journeyData.includeClientModules}
                                                           cls={"select-all-checkbox"}
                                                           onCheckboxChange={this.setModuleSetting}/>
                        <div className="invite-preference-description">
                            {S.getLocaleText("skillDetailedView.journey.configure.includeClientModules")}
                        </div>
                    </div>
                    <div className={"batch-option col-xs-6 checkbox-view {0}".format(this.state.journeyData.isPublished? "batch-option-readonly" : "")}>
                        <SkilltronUI.util.Checkbox         checked={this.state.journeyData.assignmentType === Skilltron.model.Journey.AssignmentTypes.ALL_AT_ONCE}
                                                           cls={"select-all-checkbox"}
                                                           disabled={this.state.journeyData.isPublished}
                                                           onCheckboxChange={this.setAssignmentType.bind(this, this.state.journeyData.assignmentType === 1 ? 2 : 1)}
                                                           />
                        <div className="invite-preference-description">
                            {S.getLocaleText("skillDetailedView.journey.configure.assignContentLabel")}
                        </div>
                        <div className={"description-tooltip-ctr"}>
                            <AppIcon iconCls={"icon-info"} ctrCls={"item-image show-loading-placeholder"}/>
                            <div className="assignment-type-description">
                                {S.getLocaleText("skillDetailedView.journey.configure.assignContentTooltipLabel")}
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>;
        return toReturn
    },

    setAssignmentType: function (assignmentType) {
        var selectedType = assignmentType;
        var journey = this.state.journeyData;
        var assignmentFlow = journey.assignmentFlow;
        if (selectedType === 1 && assignmentFlow === 2) {
            assignmentFlow = 1;
        }
        journey.assignmentType = selectedType;
        journey.assignmentFlow = assignmentFlow;
        this.setState({
            journeyData: journey
        });
    },

    setModuleSetting: function () {
        var journey = this.state.journeyData;
        var includeClientModules = journey.includeClientModules;
        journey.includeClientModules = !includeClientModules;
        this.setState({
            journeyData: journey
        });
    },

    getUsersUnderMapping: function () {
        this.setState({
            showUserSelectionScreen: true
        });
    },

    hideUserSelectionScreen: function () {
        this.setState({
            showUserSelectionScreen: false,
            userList:[]
        })
    },

    renderUserSelectionSCreen: function () {
        if (this.state.showUserSelectionScreen) {
            var appiParams = this.getUdfFilters()
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-uer-addition-views full-app-overlay"}>

                    <SkilltronUI.util.UserSelectionWidget key={this.state.defaultSkillMapping.mappingId}
                                                          allowMultiSelect={true}
                                                          onCancel={this.hideUserSelectionScreen}
                                                          onProcessSelection={this.setSelectedUsers}
                                                          selectedUsers={this.state.selectedUserList}
                                                          apiParams={appiParams}
                                                          user={this.props.user}
                                                          proceedButtonLabel={this.getProceedBtnLabel}
                                                          allowSelect={true}
                                                          ctrCls={"skill-user-addition-listing"} />
                </SkilltronUI.util.LocalizedOverlay>)
        }
    },

    getProceedBtnLabel: function () {
        return S.getLocaleText("common.proceed")
    },

    getUdfFilters: function () {
        var defaultSkillMapping = this.state.defaultSkillMapping;
        var qualifyingFields = defaultSkillMapping.qualifyingFields;
        var filters = qualifyingFields.map(function (item) {
            if(item.isListType()) {
                var listItemIds = item.values.map(function (data) {
                    return parseInt(data);
                })
                return {
                    fieldId: item.fieldId,
                    fieldType: item.fieldType,
                    listItemIds: listItemIds
                }
            } else {
                return {
                    fieldId: item.fieldId,
                    fieldType: item.fieldType,
                    fieldValueSearchString: item.fieldValue
                }
            }
        })
        return {
            baseUDFFilters : filters
        }
    },

    setSelectedUsers: function (users) {
        this.setState({
            selectedUserList: users,
            showUserSelectionScreen: false
        })
    },

    getProfileImagesOfFirstThree: function (userCollection) {
        var toRender = "";
        if (userCollection.length > 0) {
            var profileImages = [];
            var limit = (userCollection.length > 3) ? 3 : userCollection.length;
            for (var iterator = 0; iterator < limit; iterator++) {
                var user = userCollection[iterator];
                profileImages.push(user.profilePic ?
                    <div className="round-thumbnail"
                         style={{backgroundImage: "url({0})".format(Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.profilePic))}}/> :
                    <div className="round-thumbnail user-thumbnail"
                         title={user.userFullName}>
                        <div className="thumbnail-name">
                            {Skilltron.model.User.getProfileAlias(user.userFullName)}
                        </div>
                    </div>);
            }
            toRender = <div className={"selection-list skill-user-thumbnail-list"}>
                {profileImages}
                {userCollection.length > 3 ? S.getLocaleText("skillDetailedView.creation.importMorethan3Users").format(userCollection.length - 3) : ""}
            </div>;
        }
        return toRender;
    },

    saveJourneyDefinition: function () {
        var me = this;
        var journeyMeta = JSON.stringify({
            isPushedJourney: true,
            isPublished: this.state.journeyData.isPublished,
            assignmentType: this.state.journeyData.assignmentType,
            assignmentFlow: this.state.journeyData.assignmentFlow,
            includeClientModules: this.state.journeyData.includeClientModules,
            publishedOn: this.state.journeyData.publishedOn || new Date(),
            isAllUsersSelected: this.state.journeyData.isAllUsersSelected
        });
        var selectedUserIds = []
        if(!this.state.journeyData.isAllUsersSelected) {
            selectedUserIds = this.state.selectedUserList.map(function (item) {
                return item.userId
            })
        }
        var toSave = {
            journeyId: this.state.journeyData.journeyId,
            defaultSkillMappingId: this.state.journeyData.defaultSkillMappingId,
            isAllUsersSelected: this.state.journeyData.isAllUsersSelected,
            selectedUserIds: selectedUserIds,
            journeyMetaData: journeyMeta,
            logoIdentifier: LogoLoader.getLogoIdentifier()
        };

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.journey.savingJourneyLabel").format(this.state.journeyData.name)
        });

        var saveJourneyDefinition = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/configure"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(toSave)),
            excludeCredentials: true,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var journeyData = me.state.journeyData;
                journeyData.setJourneyMetaData();
                me.setState({
                    journeyData:journeyData
                },function () {
                    me.props.onJourneySave(journeyData)
                })
            }
        });
        saveJourneyDefinition.submitRequest();
    },
});
