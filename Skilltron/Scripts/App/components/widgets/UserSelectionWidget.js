Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");


SkilltronUI.util.UserSelectionWidget = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        resultPerPage: React.PropTypes.number,
        windowHeading: React.PropTypes.oneOfType([React.PropTypes.string, React.PropTypes.node]),
        ctrCls: React.PropTypes.string,
        fetchOnlyActiveUsers: React.PropTypes.bool,
        proceedButtonLabel: React.PropTypes.any,
        onProcessSelection: React.PropTypes.func,
        extraQueryParams: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        user: React.PropTypes.object,
        userIdsToDisable: React.PropTypes.array,
        userIdsToExclude: React.PropTypes.array,
        moduleId: React.PropTypes.number,
        rowSelectable: React.PropTypes.bool,
        onRowSelection: React.PropTypes.func,
        additionalOptions: React.PropTypes.array,
        additionalColumns: React.PropTypes.array,
        additionalButtons: React.PropTypes.array,
        showStratifiedUserCount: React.PropTypes.bool,
        excludeSelectedUsers: React.PropTypes.bool,
        allowMultiSelect: React.PropTypes.bool,
        additionalUserFilters: React.PropTypes.array,
        apiUrl: React.PropTypes.string,
        apiType: React.PropTypes.string,
        apiParams: React.PropTypes.object,
        onRowChecked: React.PropTypes.func,
        allowSelect: React.PropTypes.bool,
        toValidateEmailIds: React.PropTypes.bool,
        isTimePeriodFilterAllowed: React.PropTypes.bool,
        timePeriodFilterLabels: React.PropTypes.object,
        onSelectAll: React.PropTypes.func,
        udfFromSummary: React.PropTypes.bool,
        userDefinedFields: React.PropTypes.array,
        allowSelectAllUsers: React.PropTypes.bool,
        toIncludeTeamFilter: React.PropTypes.bool,
        excludeLockedUsers: React.PropTypes.bool,
        sortSelectedUsers: React.PropTypes.array,
        toIncludeUserStatusFilter: React.PropTypes.bool,
        proceedButtonTooltip: React.PropTypes.string,
        assignmentUsersCount: React.PropTypes.number,
        allowSelectAllPageUsers: React.PropTypes.bool,
        rowAlert: React.PropTypes.func,
        onBeforeRowSelect: React.PropTypes.func,
        onResponseParser: React.PropTypes.func,
        toIncludeSensitiveFields: React.PropTypes.bool,
        customColumns: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            resultPerPage: 25,
            proceedButtonLabel: function () {
                return S.getLocaleText("widgets.userSelectionWidget.selectUsersLabel");
            },
            ctrCls: "",
            searchData: null, // added to check and send searchdata on pagination fetch
            onProcessSelection: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            windowHeading: "",
            extraQueryParams: null,
            selectedUsers: [],
            fetchOnlyActiveUsers: true,
            userIdsToDisable: [],
            userIdsToExclude: [],
            moduleId: 0,
            rowSelectable: false,
            onRowSelection: Utils.emptyFn,
            onRowChecked: Utils.emptyFn,
            additionalOptions: [],
            showStratifiedUserCount: false,
            additionalColumns: [],
            additionalButtons: [],
            excludeSelectedUsers: true,
            allowMultiSelect: true,
            additionalUserFilters: [],
            apiUrl: "",
            apiType: Heuristix.AjaxCaller.MethodTypes.POST,
            apiParams: {},
            allowSelect: true,
            toValidateEmailIds: false,
            isTimePeriodFilterAllowed: false,
            timePeriodFilterLabels: {},
            allowSelectAllUsers: true,
            userDefinedFields: [],
            toIncludeTeamFilter: false,
            excludeLockedUsers: false,
            toIncludeUserStatusFilter: false,
            sortSelectedUsers: [],
            proceedButtonTooltip: "",
            assignmentUsersCount: 0,
            allowSelectAllPageUsers: true,
            rowAlert: () => null,
            onBeforeRowSelect: null,
            onResponseParser: null,
            toIncludeSensitiveFields: false,
            customColumns: []
        };
    },

    getInitialState: function () {
        return {
            userList: [],
            allUsersSelected: false,
            totalUserCount: 0,
            inactiveUserCount: 0,
            unlicensedUserCount: 0,
            columnData: [],
            selectedUsers: this.props.selectedUsers.length !== 0 ? this.props.selectedUsers : [],
            currentPaginationIndex: 1,
            fetchingUserEntries: false,
            additionalAllocatedOptions: [],
            showPreferredLanguage: this.props.apiUrl==="" ? true : false
        }
    },

    componentDidMount: function () {
        this.searchUsers(1);
        if (this.anyOptionsToRenderOutsideMenu()) {
            window.addEventListener('resize', this.checkAndOptimallyRenderAdditionalOptions);
            Skilltron.app.AppHelper.bind("corporateflow:userswidgetresize", this.checkAndOptimallyRenderAdditionalOptions, this);
        }
    },

    anyOptionsToRenderOutsideMenu: function () {
        var attemptRenderOutsideMenuOptions = this.props.additionalOptions.filter(function(option){
            return option.attemptRenderOutsideMenu === true;
        });
        return attemptRenderOutsideMenuOptions.length > 0;
    },

    componentWillUnmount: function() {
        window.removeEventListener('resize', this.checkAndOptimallyRenderAdditionalOptions);
        Skilltron.app.AppHelper.unbind("corporateflow:userswidgetresize", this.checkAndOptimallyRenderAdditionalOptions, this);
    },

    updateAdditionalBtnAllocation: function(){
        var wrapperEl = this.refs.userSelectionHeader,
            totalUsersDisplayLabel = this.refs.totalUsersDisplayLabel,
            userSearchFilter = this.refs.userSearchFilter,
            headerButtons = this.refs.headerButtons,
            wrapperWidth = wrapperEl ? wrapperEl.getBoundingClientRect().width : 0,
            totalUsersDisplayLabelWidth = totalUsersDisplayLabel ? totalUsersDisplayLabel.getBoundingClientRect().width : 0,
            userSearchFilterWidth = userSearchFilter ? userSearchFilter.getBoundingClientRect().width : 0,
            headerButtonsWidth = headerButtons ? headerButtons.getBoundingClientRect().width : 0;
        return Math.floor(wrapperWidth - (totalUsersDisplayLabelWidth + userSearchFilterWidth + headerButtonsWidth));
    },

    checkAndOptimallyRenderAdditionalOptions: function(){
        var buttonWidth = 160; // Assign button width as static
        var allowedSpaceWidth = this.updateAdditionalBtnAllocation();
        var allowedButtonCount = Math.floor(allowedSpaceWidth / buttonWidth);
        var additionalAllocatedOptions = [];
        this.props.additionalOptions.forEach(function(data, index){
            if (index < allowedButtonCount && data.attemptRenderOutsideMenu) {
                additionalAllocatedOptions.push(data);
            }
        });
        this.setState({
            additionalAllocatedOptions: additionalAllocatedOptions
        });
    },

    checkAndOptimallyRenderMenuOptions: function () {
        var additionalMenuOption = [];
        if (this.props.additionalOptions.length !== this.state.additionalAllocatedOptions.length) {
            additionalMenuOption = this.props.additionalOptions.filter(function (option) {
                return !this.state.additionalAllocatedOptions.some(function (allocatedOption) {
                    return JSON.stringify(option) === JSON.stringify(allocatedOption)
                });
            }, this);
        }
        return additionalMenuOption;
    },

    searchUsers: function (pageIndex, searchData) {
        var me = this;
        let toIncludeSensitiveFields = this.props.toIncludeSensitiveFields ? this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS) : false;
        this.props.apiParams['toIncludeSensitiveFields'] = toIncludeSensitiveFields;
        var params = JSON.parse(JSON.stringify(this.props.apiParams));
        var apiUrl = "";
        if (this.props.apiType === Heuristix.AjaxCaller.MethodTypes.POST) {
            params = Utils.extend(params, {
                fetchOnlyActiveUsers: this.props.fetchOnlyActiveUsers,
                fetchAllUsers: this.state.allUsersSelected,
                excludeSelectedUsers: this.props.excludeSelectedUsers,
                userIdsToExclude: this.props.userIdsToExclude,
                pagingInfo: {
                    pageSize: this.props.resultPerPage
                },
                sortByField: this.state.sortColumn,
                sortOrder: this.state.sortOrder,
                fetchUserWithValidEmailIds: this.props.toValidateEmailIds,
                includeSkillScore: me.props.user.toIncludeSkillScoreInUserSearch(),
                excludeLockedUsers: this.props.excludeLockedUsers,
                sortSelectedUsers: me.props.sortSelectedUsers
            });
            if (searchData) {
                params = Utils.extend(params, searchData);
            }
            if (this.props.extraQueryParams) {
                Utils.extend(params, this.props.extraQueryParams);
            }
            params.pagingInfo.pageNumber = pageIndex ? pageIndex : 1;
            if (this.props.moduleId) {
                params.moduleId = this.props.moduleId;
            }
        }
        if (!this.state.allUsersSelected) {
            this.setState({
                fetchingUserEntries: true
            });
        }
        if (this.props.apiUrl !== "") {
            apiUrl = Skilltron.app.AppHelper.getServerUrl(this.props.apiUrl);
        } else {
            apiUrl = Skilltron.app.AppHelper.getServerUrl(this.state.allUsersSelected ? "api/user/searchAllUsers" : "api/user/searchUsers");
        }

        var searchUsers = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            callType: this.props.apiType,
            parameterString: JSON.stringify(params),
            callback: function (data) {
                var result = JSON.parse(data);
                if(me.props.onResponseParser){
                    result = me.props.onResponseParser(result);
                }
                var userDetails = result.userDetails;
                if (me.state.allUsersSelected) {
                    if (me.props.onSelectAll && userDetails) {
                        me.setState({
                            selectedUsers: userDetails,
                            allUsersSelected: false
                        }, function () {
                            me.props.onRowChecked(me.state.selectedUsers);
                        });
                    } else {
                        var userIds = result.map(function (userId) {
                            return {"userId": userId}
                        });
                        me.setState({
                            selectedUsers: userIds,
                            allUsersSelected: false
                        });
                    }
                } else {
                    var userList = [];
                    if (userDetails.length !== 0) {
                        var isSortable = !me.props.user.isPIIDataEncrypted();
                        var defaultColumns = [
                            {
                                fieldDisplayName: S.getLocaleText("common.userFullName"),
                                fieldKey: 'userDisplayName',
                                ctrCls: 'user-display-name',
                                sortable: isSortable,
                                renderer: function (data) {
                                    const userDisplayName = Skilltron.app.AppHelper.toTitleCase(`${data.userFirstName || ""} ${data.userLastName || ""}`);
                                    const isYou = data.userId === me.props.user.userId;
                                    if(isYou) {
                                        return <p className="display-name">
                                            <span className="name-text">{userDisplayName}</span>
                                            <span className="you-tag" title={S.getLocaleText("common.you")}>
                                                {S.getLocaleText("common.you")}
                                            </span>
                                        </p>;
                                    }
                                    return userDisplayName;
                                }
                            },
                            {
                                fieldDisplayName: S.getLocaleText("common.userName"),
                                fieldKey: 'userName',
                                sortable: isSortable
                            },
                            {
                                fieldDisplayName: S.getLocaleText("common.userEmail"),
                                fieldKey: 'email',
                                sortable: isSortable
                            },
                            {
                                fieldDisplayName: S.getLocaleText("common.createdOn"),
                                fieldKey: 'createdOn',
                                ctrCls: 'large-cell-column',
                                renderer: function (data) {
                                    return moment(data.createdOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat())
                                }
                            }
                        ];

                        if(me.props.user.toCapturePreferredLanguage() && me.state.showPreferredLanguage){
                            defaultColumns.push({
                                fieldDisplayName: S.getLocaleText("common.userPreference"),
                                fieldKey: 'userPreferredLanguage',
                                sortable: false,
                                renderer: function (data) {
                                    var languageOptions = Skilltron.app.AppHelper.getLanguageOptions();
                                    var languageOption = languageOptions.find(function (langOption) {
                                        return data.userPreferredLanguage && data.userPreferredLanguage === langOption.lang.toLowerCase();
                                    });

                                    if(languageOption)
                                        return languageOption.display;
                                    else
                                        return '';
                                }
                            });
                        }

                        if(me.canDisplaySkillScore()){
                            defaultColumns.push({
                                fieldDisplayName: S.getLocaleText("skillDetailedView.journey.skillScore"),
                                fieldKey: 'skillScore',
                                renderer: function(data) {
                                    return Math.round(data.skillScore)
                                }
                            });
                        }

                        if (me.props.allowSelect) {
                            const isSingleSelect = !me.props.allowMultiSelect;
                            const checkboxCls = isSingleSelect ? "radio-variant" : "";
                            defaultColumns = [{
                                fieldDisplayName: '',
                                fieldKey: '',
                                checkboxField: true,
                                ctrCls: 'checkbox-ctr',
                                columnHeaderRenderer: function () {
                                    return <SkilltronUI.util.Checkbox
                                        cls={checkboxCls}
                                        disabled={isSingleSelect || !me.props.allowSelectAllUsers}
                                        checked={me.state.selectedUsers.length !== 0 && ( me.isUserListSubsetOfSelectedUsers() || me.state.selectedUsers.length === me.state.totalUserCount)}
                                        onCheckboxChange={me.selectDesectAllUsers.bind(null, false)}/>
                                },
                                renderer: function (data) {
                                    const isUserSelected = me.state.selectedUsers.find(({userId})=> userId === data.userId);
                                    return <SkilltronUI.util.Checkbox
                                        cls={checkboxCls}
                                        checked={isUserSelected || me.state.allUsersSelected ? true : false}
                                        onCheckboxChange={me.addRemoveUser.bind(null, data)}/>
                                }
                            }].concat(defaultColumns);
                        }

                        if (me.props.additionalColumns.length > 0) {
                            defaultColumns = defaultColumns.concat(me.props.additionalColumns);
                        }

                        var userDefinedColumns = [];
                        if(!me.props.udfFromSummary) {
                            userDetails[0].userFields.forEach(function (field) {
                                userDefinedColumns.push({
                                    fieldDisplayName: field.fieldName,
                                    fieldKey: "udf_{0}".format(field.fieldId),
                                    fieldId: field.fieldId
                                });
                            });

                            userDefinedColumns.sort(function (a, b) {
                                var x = a.fieldDisplayName.toLowerCase();
                                var y = b.fieldDisplayName.toLowerCase();
                                if (x < y) {
                                    return -1;
                                }
                                if (x > y) {
                                    return 1;
                                }
                                return 0;
                            });
                            userList = userDetails;
                            userList.forEach(function (userInfo) {
                                userInfo.userFields.forEach(function (field, index) {
                                    userInfo["udf_{0}".format(field.fieldId)] = field.fieldValue;
                                });
                            });
                        } else {
                            var formattedUDFColumns = [];
                            if ((me.props.userDefinedFields && me.props.userDefinedFields.length > 0) && userDetails.length > 0) {
                                formattedUDFColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(userDetails[0], me.props.userDefinedFields)
                            }

                            formattedUDFColumns.forEach(function (field) {
                                userDefinedColumns.push({
                                    fieldDisplayName: field.name,
                                    fieldKey: field.key,
                                    sortable: true
                                });
                            });
                            userList = userDetails;
                        }
                        defaultColumns = defaultColumns.concat(userDefinedColumns);
                    }

                    if(me.props.customColumns.length > 0){
                        me.props.customColumns.forEach(function(column){
                            const index = column.fieldIndex;
                            defaultColumns?.splice(index, 0, column.config);
                        });
                    }

                    me.setState({
                        columnData: userDetails.length === 0 ? me.state.columnData : defaultColumns,
                        userList: userList,
                        fetchingUserEntries: false,
                        totalUserCount: result.totalUserCount,
                        inactiveUserCount: result.inactiveUserCount,
                        unlicensedUserCount: result.unlicensedUserCount,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    }, function () {
                        if (me.anyOptionsToRenderOutsideMenu()) {
                            me.checkAndOptimallyRenderAdditionalOptions();
                        }
                    });
                }
            }
        });
        searchUsers.submitRequest();
    },

    isUserListSubsetOfSelectedUsers: function () {
        var isSubset = true;
        this.state.userList.forEach(function (userData) {
            var isUserPresent = this.state.selectedUsers.find(function (userInfo) {
                return userData.userId === userInfo.userId
            });
            if (!isUserPresent) {
                isSubset = false;
            }
        }, this);
        return isSubset;
    },

    selectDesectAllUsers: function (selectDeselectAcrosspages) {
        const { onBeforeRowSelect } = this.props;
        if (selectDeselectAcrosspages) {
            this.setState({
                allUsersSelected: !this.state.allUsersSelected
            }, this.searchUsers.bind(null, 1, this.state.searchData));
        } else {
            var me = this;
            var getPopulatedArray = function () {
                var selectedUsers = me.state.selectedUsers,
                    arrayRequiresDeselection = me.state.selectedUsers.length !== 0 && me.isUserListSubsetOfSelectedUsers();
                JSON.parse(JSON.stringify(me.state.userList)).forEach(function (userData) { // deepcopying and iterating over array
                    var userIndex = 0;
                    var isUserDisabled = me.props.userIdsToDisable.contains(userData.userId);
                    var isUserPresent = selectedUsers.find(function (userInfo, index) {
                        if (userData.userId === userInfo.userId) {
                            userIndex = index;
                        }
                        return userData.userId === userInfo.userId
                    });
                    if (arrayRequiresDeselection) {
                        if (isUserPresent) {
                            selectedUsers.splice(userIndex, 1)
                        }
                    } else if (!isUserPresent && !isUserDisabled && (onBeforeRowSelect == null || onBeforeRowSelect(userData))) {
                        selectedUsers.push(userData);
                    }
                });
                return selectedUsers;
            };
            this.setState({
                selectedUsers: getPopulatedArray()
            }, function () {
                this.props.onRowChecked(this.state.selectedUsers);
            });
        }
    },

    clearSelectedUsers: function () {
        this.setState({
            allUsersSelected: false,
            selectedUsers: []
        });
    },

    addRemoveUser: function (userData) {
        const { onBeforeRowSelect } = this.props;
        if(onBeforeRowSelect && !onBeforeRowSelect(userData)){
            return;
        }
        var index = -1, userIsPresent = false;
        var selectedUserList = [];
        if (!this.props.allowMultiSelect) {
            selectedUserList.push(userData);
        }
        else {
            this.state.selectedUsers.forEach(function (userInfo, i) {
                if (userInfo.userId === userData.userId) {
                    index = i;
                    userIsPresent = true;
                }
            });
            selectedUserList = this.state.selectedUsers;
            if (userIsPresent) {
                selectedUserList.splice(index, 1);
            }
            else {
                selectedUserList.push(userData);
            }
        }

        this.setState({
            selectedUsers: selectedUserList
        }, function () {
            this.props.onRowChecked(selectedUserList);
        });
    },

    showEmptyData: function () {
        return (<div className={"user-search-widget-ctr {0}".format(this.props.ctrCls)}>
            {S.getLocaleText("widgets.userSelectionWidget.emptyUsers")}
        </div>);
    },

    showFetchingMessage: function () {
        return (<div className={"user-search-widget-ctr {0}".format(this.props.ctrCls)}>
            <div className="animated-spinner-2"/>
            <div>{S.getLocaleText("widgets.userSelectionWidget.fetchingUserList")}</div>
        </div>);
    },

    canDisplaySkillScore: function(){
        return this.props.user.toIncludeSkillScoreInUserSearch()
            && (this.props.moduleId > 0
                || (this.props.apiParams.skillFilterInfo || {skillId: 0}).skillId > 0
        );
    },

    showData: function () {
        var additionalUserFilters = this.props.additionalUserFilters || [];

        if(this.canDisplaySkillScore() && additionalUserFilters.findIndex(function(filter){ return filter.key === "skillScore"}) === -1){
            additionalUserFilters = additionalUserFilters.concat({
                key: "skillScore",
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.skillScoreLabel"),
                type: "numeric"
            });
        }

        //userPreferredLanguage filter to be added if apiUrl is not passed to this component and "api/user/searchAllUsers" or "api/user/searchUsers" used as user search apiUrl
        if (this.props.user.toCapturePreferredLanguage() && this.state.showPreferredLanguage) {
            additionalUserFilters = additionalUserFilters.concat({
                type: "list",
                key: "userPreferredLanguage",
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.userPreferredLanguageLabel"),
                multiSelect: true,
                options: this.getLanguageOption()
            });
        }
        var hideTooltip = this.props.proceedButtonTooltip ? this.state.selectedUsers.length >= this.props.assignmentUsersCount : true
        var userSelectedLbl = this.state.selectedUsers.length <= 1
            ? S.getLocaleText("widgets.userSelectionWidget.userSelected").format(this.state.selectedUsers.length)
            : S.getLocaleText("widgets.userSelectionWidget.usersSelected").format(this.state.selectedUsers.length);
        var footCtr = (
            <div className="foot-ctr">
                <div className="user-count-ctr">
                    <div className={"users-selected-label"}>
                        {userSelectedLbl}
                        {this.state.selectedUsers.length === 0
                            ? null
                            : <span className="clear-selection" onClick={this.clearSelectedUsers}>Clear</span>}
                    </div>
                </div>
                <div className={"user-search-pagination"}>{this.getPaginationIndex()}</div>
                <div className={"total-users-label"}>
                    {S.getLocaleText("widgets.userSelectionWidget.userShowingInfo").format((this.props.resultPerPage * (this.state.currentPaginationIndex - 1) + 1), (this.props.resultPerPage * (this.state.currentPaginationIndex - 1) + this.state.userList.length), this.state.totalUserCount)}
                </div>
            </div>
        );
        var allowcatedOptions = [];
        this.state.additionalAllocatedOptions.forEach(function(item, index){
            allowcatedOptions.push(
                <AppButton
                    key={index}
                    buttonLabel={item.displayValue}
                    buttonCls={"cta-button " + item.ctrCls}
                    buttonIconCls={item.iconCls}
                    isNewIcon={item.isNewIcon === true}
                    disabled={this.state.selectedUsers.length === 0 && item.disableItem}
                    clickHandler={item.trigger.bind(null, this.state.selectedUsers, null, this.clearSelectedUsers)}/>
            );
        }, this)
        var cls = this.state.additionalAllocatedOptions.length === this.props.additionalOptions.length ? "allocated-all" : "";
        var renderAllowcatedOptions = allowcatedOptions.length > 0
            ? (<div className={"additional-allocated-wrapper {0}".format(cls)}>
                {allowcatedOptions}
            </div>)
            : null;
        var renderUI = (<div className={"user-search-widget-ctr " + this.props.ctrCls}>
            <div className="heading-ctr full-width" ref={"userSelectionHeader"}>
                {this.props.showStratifiedUserCount ? <div className="stratified-user-count-card">
                    <div className="stat">
                        <div className="count">{this.state.totalUserCount}</div>
                        <span className="user-strata">{S.getLocaleText("widgets.userSelectionWidget.totalUsers")}</span>
                    </div>
                    <div className="divider"></div>
                    <div className="stat">
                        <div className="count">{this.state.inactiveUserCount}</div>
                        <span className="user-strata">{S.getLocaleText("widgets.userSelectionWidget.inactiveUsers")}</span>
                    </div>
                    <div className="divider"></div>
                    <div className="stat">
                        <div className="count">{this.state.unlicensedUserCount}</div>
                        <span className="user-strata">{S.getLocaleText("widgets.userSelectionWidget.unlicensedUsers")}</span>
                        <SkilltronUI.util.Tooltip message={S.getLocaleText("widgets.userSelectionWidget.tooltipMessage")}
                            position={Skilltron.model.PositionTypes.BOTTOM} ctrCls={"tooltip-dark unlicensed-users-tooltip"}>
                            <AppIcon iconCls={"icon-info-circle"} isNewIcon/>
                        </SkilltronUI.util.Tooltip>
                   </div>
                </div> : 
                <div className={"total-users"} ref={"totalUsersDisplayLabel"}>
                    {this.props.windowHeading || S.getLocaleText("widgets.userSelectionWidget.selectUsersLabel")}
                </div>}
                <div className={"user-search-control-wrapper col-lg-12 {0}".format(!this.anyOptionsToRenderOutsideMenu() ? "align-to-right" : "")}
                    ref={"userSearchFilter"}>
                    <SkilltronUI.util.UserSearchFilter
                        onSearch={this.onSearch}
                        additionalUserFilters={additionalUserFilters}
                        isTimePeriodFilterAllowed={this.props.isTimePeriodFilterAllowed}
                        timePeriodFilterLabels={this.props.timePeriodFilterLabels}
                        user={this.props.user}
                        toIncludeTeamFilter={this.props.toIncludeTeamFilter}
                        toIncludeUserStatusFilter={this.props.toIncludeUserStatusFilter}
                    />
                </div>
                {renderAllowcatedOptions}
                <div className="header-buttons" ref={"headerButtons"}>
                    {this.displayMoreOptions()}
                </div>
            </div>
            <Scrollbars className="user-listing-ctr">
                {this.getUserListing()}
            </Scrollbars>
            {this.state.userList.length !== 0 ? footCtr : null}
            <div className={"button-container full-width text-center"}>
                <AppButton
                    buttonLabel="common.closeButton"
                    buttonCls="secondary-button cancel-btn"
                    buttonIconCls="icon-close-delete"
                    clickHandler={this.props.onCancel}/>
                <SkilltronUI.util.Tooltip
                    message={this.props.proceedButtonTooltip}
                    position={Skilltron.model.PositionTypes.TOP}
                    ctrCls={"userselection-procee-button-tooltip"}
                    hideTooltip={hideTooltip}>
                    <AppButton
                        buttonIconCls="icon-correct"
                        buttonCls="preceed-btn"
                        disabled={this.state.selectedUsers.length === 0 || this.state.selectedUsers.length < this.props.assignmentUsersCount}
                        buttonLabel={this.getProceedLabel()}
                        clickHandler={this.saveSelectedUsers}/>
                </SkilltronUI.util.Tooltip>
                {this.props.additionalButtons}
            </div>
        </div>);

        return renderUI;
    },

    saveSelectedUsers: function () {
        var selectedUsers = [];
        for (var i = 0; i < this.state.selectedUsers.length; i++) {
            var user = this.state.selectedUsers[i];
            user.userFullName = user.userFirstName + " " + user.userLastName;
            selectedUsers.push(user);
        }
        this.props.onProcessSelection(selectedUsers);
    },

    getProceedLabel: function () {
        return this.props.proceedButtonLabel(this.state.selectedUsers.length);
    },

    onSearch: function (searchData) {
        this.setState({
            currentPaginationIndex: 1,
            totalUserCount: 0,
            searchData: searchData
        });
        this.searchUsers(1, searchData);
    },

    getPaginationIndex: function () {
        var pageCount = Math.ceil(this.state.totalUserCount / this.props.resultPerPage);
        var paginatorIndices = [];

        if (pageCount < 10) {
            for (x = 1; x <= pageCount; x++) {
                paginatorIndices.push(
                <div
                    onClick={this.updatePageIndex.bind(null, x)}
                    className={"paginator-cell {0}".format(this.state.currentPaginationIndex === x ? 'active' : '')}
                    key={'paginator-cell-{0}'.format(x)}>{x}</div>)
            }
        } else {
            for (x = 1; x <= pageCount; x++) {
                var paginationCell = (
                    <div onClick={this.updatePageIndex.bind(null, x)}
                        className={"paginator-cell {0}".format(this.state.currentPaginationIndex === x ? 'active' : '')}
                        key={'paginator-cell-{0}'.format(x)}>{x}</div>);
                if (x < 4 || x > pageCount - 3 || x === (this.state.currentPaginationIndex - 1) || x === (this.state.currentPaginationIndex + 1)) {
                    paginatorIndices.push(paginationCell)
                } else if (x === 4 || x === pageCount - 3) {
                    if (x === this.state.currentPaginationIndex) {
                        paginatorIndices.push(paginationCell)
                    } else {
                        paginatorIndices.push(<div
                            className={"{0}".format((this.state.currentPaginationIndex > 4 && this.state.currentPaginationIndex < pageCount - 3) ? 'pagination-minimize' : '')}
                            key={'paginator-cell-{0}'.format(x)}>{'...'}</div>)
                    }
                } else if (x >= 4 && x === this.state.currentPaginationIndex) {
                    paginatorIndices.push(paginationCell)
                }
            }
        }

        var renderUI = (
            <div className="paginator-ctr">
                <div onClick={this.updatePageIndex.bind(null, this.state.currentPaginationIndex - 1)}
                    className={"paginator-btns {0}".format(this.state.currentPaginationIndex <= 1 ? 'disabled' : '')}>
                    {'<<'}
                </div>
                {paginatorIndices}
                <div onClick={this.updatePageIndex.bind(null, this.state.currentPaginationIndex + 1)}
                    className={"paginator-btns {0}".format(this.state.currentPaginationIndex >= pageCount ? 'disabled' : '')}>
                    {'>>'}
                </div>
            </div>
        );

        return pageCount === 1 || this.state.userList.length === 0 ? null : renderUI;
    },

    updatePageIndex: function (index) {
        // if caching is available. will be used in later iteration
        // var updatedPageEntriesOnState = this.state.userList.slice( ((this.state.currentPaginationIndex - 1) * this.props.resultPerPage) , (this.props.resultPerPage * this.state.currentPaginationIndex));
        if (!this.state.fetchingUserEntries && (1 <= index) && (index <= Math.ceil(this.state.totalUserCount / this.props.resultPerPage))) {
            this.setState({
                currentPaginationIndex: index
            });
            if (this.state.searchData !== null) {
                this.searchUsers(index, this.state.searchData);
            } else {
                this.searchUsers(index);
            }
            /*if(updatedPageEntriesOnState.length === 0){
            }else{
              console.log('Getting Cached results');
              this.setState({
                currentPaginationIndex: index
              });
            }*/
        }
    },

    getUserListing: function () {
        var renderUI = [
            this.getListingHead(),
            this.getSelectAllUsersUI(),
            this.getListingRows()
        ];
        return renderUI;
    },

    getSelectAllUsersUI: function () {
        if(!this.props.allowSelectAllPageUsers){
            return null;
        }
        var msg;
        var allUsersSelected = this.state.totalUserCount === this.state.selectedUsers.length;
        var isOnlyCurrentPageSelected = this.state.userList.length === this.state.selectedUsers.length;
        if (allUsersSelected) {
            msg = S.getLocaleText("widgets.userSelectionWidget.allUsersSelected", true, this.state.selectedUsers.length).format(this.state.totalUserCount);
        }
        else if (isOnlyCurrentPageSelected) {
            msg = S.getLocaleText("widgets.userSelectionWidget.currentPageSelectedUser", true, this.state.selectedUsers.length).format(this.state.selectedUsers.length);
        }
        else {
            msg = S.getLocaleText("widgets.userSelectionWidget.multipleUsers").format(this.state.selectedUsers.length);
        }
        var selectedAllPopup = (<div key={'getSelectAllUsersUI'} className="all-selected-users-ctr">
            <span className="message-text">{msg}</span>
            <span
                className="clickable"
                onClick={!allUsersSelected ? this.selectDesectAllUsers.bind(null, true) : this.clearSelectedUsers}>
                {allUsersSelected
                    ? S.getLocaleText("widgets.userSelectionWidget.clearSelection")
                    : S.getLocaleText("widgets.userSelectionWidget.selectAllUsers").format(this.state.totalUserCount)}
            </span>
        </div>);

        if (this.state.selectedUsers.length === 0 || this.state.totalUserCount === 0) {
            return null;
        }
        else if (this.isUserListSubsetOfSelectedUsers() || allUsersSelected) {
            return selectedAllPopup;
        }
        else {
            return null;
        }

    },

    getListingHead: function () {
        var renderUI = (
            <div key={'getListingHead'} className="header-ctr">
                {this.state.columnData.map(function (columnData, index) {
                    var sortorder = this.state.sortOrder == Skilltron.model.SortOrder.ASC ? Skilltron.model.SortOrder.DESC : Skilltron.model.SortOrder.ASC;
                    var ctrCls = this.state.sortColumn == columnData.fieldKey ? "sort-{0}".format(this.state.sortOrder) : "sort-asc-disabled";
                    var isSortable = columnData.fieldKey !== "" && (typeof columnData.sortable === "undefined" || columnData.sortable);
                    var columnElement = (
                        <div key={'header-cell-{0}'.format(index)}
                            className={"header-text cell {0} {1}".format(columnData.ctrCls || '', (isSortable || columnData.checkboxField) ? '' : 'sort-disabled')}
                            onClick={!isSortable ? Utils.emptyFn : this.changeSortOrder.bind(this, columnData, sortorder)}>
                            <div className={isSortable ? "sortable-header-text" : ""}
                                title={columnData.fieldDisplayName}>
                                {columnData.columnHeaderRenderer
                                    ? columnData.columnHeaderRenderer()
                                    : columnData.fieldDisplayName}
                            </div>
                            {!isSortable ? null
                                : (<div className="sortable-icon">
                                    <AppIcon iconCls="icon-join" ctrCls={ctrCls}/>
                                </div>)}
                        </div>
                    );
                    return (columnElement);
                }, this)}
            </div>
        );

        return renderUI;
    },

    changeSortOrder: function (column, sortOrder) {
        if (this.state.fetchingUserEntries) {
            return;
        }
        if (typeof column.sortable !== "undefined" && !column.sortable) {
            return;
        }
        this.setState({
            sortOrder: sortOrder,
            sortColumn: column.fieldKey
        }, function () {
            if (this.state.searchData != null)
                this.searchUsers(this.state.currentPaginationIndex, this.state.searchData);
            else {
                this.searchUsers(this.state.currentPaginationIndex);
            }
        });
    },

    getListingRows: function () {
        const key = "getListingRows";
        const { fetchingUserEntries, userList, columnData } = this.state;
        if (!fetchingUserEntries) {
            if (userList.length !== 0) {
                var rows = userList.map((userData) => {
                    var cls = this.props.userIdsToDisable.contains(userData.userId) ? "disabled-row" : "";
                    var selectableCls = !this.props.rowSelectable ? " not-selectable" : "";
                    var allowSelect = (!this.props.userIdsToDisable.contains(userData.userId) && this.props.rowSelectable) ? true : false;
                    var row = (
                        <div key={"row-{0}".format(userData.userId)}
                            className={"listing-row " + cls + selectableCls}
                            onClick={allowSelect ? this.props.onRowSelection.bind(null, userData) : Utils.emptyFn}>
                            {columnData.map(function (columnInfo, index) {
                                if (columnInfo.renderer) {
                                    if (columnInfo.checkboxField) {
                                        return <div key={"chk-{0}".format(index)}
                                            onClick={this.onCheckboxClick}
                                            className={"cell {0}".format(columnInfo.ctrCls || '')}>
                                            {columnInfo.renderer(userData)}
                                        </div>;
                                    } else {
                                        return <div key={'cell-{0}'.format(index)}
                                            className={"cell {0}".format(columnInfo.ctrCls || '')}>
                                            {columnInfo.renderer(userData) || '-'}
                                        </div>;
                                    }
                                } else {
                                    return <div key={'cell-{0}'.format(index)}
                                        className={"cell {0}".format(columnInfo.ctrCls || '')}>
                                        {userData[columnInfo.fieldKey] ? userData[columnInfo.fieldKey] : '-'}
                                    </div>;
                                }
                            }, this)}
                        </div>);
                    var alert = this.props.rowAlert(userData);
                    if(alert){
                        return (
                        <div key={"row-{0}".format(userData.userId)} className="listing-row-wrapper">
                            {row}
                            <div className="alert-reason">
                                <AppIcon iconCls="icon-alert" ctrCls="alert-icon"/>
                                <div className="alert-reason-text">{alert}</div>
                            </div>
                        </div>)
                    }
                    return row;
                });

                var renderUI = (
                    <div key={key} className="rows-ctr">
                        {rows}
                    </div>
                );

                return renderUI;
            } else {
                return (
                    <div key={key} className="rendering-rows-ctr">
                        <div>{S.getLocaleText("widgets.userSelectionWidget.noUsersMatching")}</div>
                    </div>
                )
            }
        } else {
            var loadingUI = (
                <div key={key} className="rendering-rows-ctr">
                    <div className="animated-spinner-2"/>
                    <div>{S.getLocaleText("widgets.userSelectionWidget.fetchingUserList")}</div>
                </div>
            );
            return loadingUI;
        }
    },

    onCheckboxClick: function (e) {
        e.stopPropagation();
    },

    displayMoreOptions: function () {
        var optionsItems = this.checkAndOptimallyRenderMenuOptions();
        if (optionsItems.length > 0) {
            var me = this;
            var catchClickEvent = function (e) {
                e.stopPropagation();
            };
            var optionRenderer = function (dropdownItem) {
                var cls = (dropdownItem.ctrCls || "");
                if(dropdownItem.value == "notify"){
                    cls += (me.state?.userList?.length > 0 ? "" : " disabled");
                }
                else{
                    cls += (me.state.selectedUsers.length === 0 && dropdownItem.disableItem ? " disabled" : "");
                }

                return (
                    <div className={"user-context-item " + cls}>
                        <AppIcon iconCls={dropdownItem.iconCls}/>
                        <div className="item-text">{dropdownItem.displayValue}</div>
                    </div>);
            };

            return (
                <div onClick={catchClickEvent} className="">
                    <SelectControl
                        name="form-field-name"
                        className={"more-options-dropdown"}
                        ref={"dropdownbox"}
                        value={""}
                        optionRenderer={optionRenderer}
                        placeholder="..."
                        searchable={false}
                        clearable={false}
                        options={optionsItems}
                        onChange={this.triggerModuleManipulationOption}/>
                </div>);
        }
    },

    triggerModuleManipulationOption: function (selectedOption) {
        var optionToTrigger = this.props.additionalOptions.find(function (item) {
            return item.value === selectedOption.value;
        }, this);
        if (optionToTrigger) {
            if (this.state.selectedUsers.length === 0 && optionToTrigger.disableItem) {
                return;
            }
            if (optionToTrigger.toIncludeSelectedFilters === true && this.state.searchData) {
                optionToTrigger.trigger(this.state.selectedUsers, this.state.searchData, this.clearSelectedUsers());
            }
            else {
                optionToTrigger.trigger(this.state.selectedUsers, optionToTrigger.value,this.clearSelectedUsers());
            }
        }
    },

    getLanguageOption: function () {
        var me = this;
        var languageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        var logoConfig = LogoLoader.getLogoConfig();
        var filteredLangOptions = [];

        filteredLangOptions.push(
            {
                value: '',
                label: 'Not Set'
            });

        if (logoConfig.languages && logoConfig.languages.length > 0) {
            logoConfig.languages.forEach(function (language) {
                var languageOption = languageOptions.find(function (langOption) {
                    return language === langOption.lang;
                });
                if (languageOption) {
                    filteredLangOptions.push(
                        {
                            value: languageOption.lang,
                            label: languageOption.display
                        }
                    );
                }
            });
        }
        else {
            languageOptions.forEach(function (language) {
                filteredLangOptions.push(
                    {
                        value: language.lang,
                        label: language.display
                    });
            });
        }
        return filteredLangOptions;
    }

});
