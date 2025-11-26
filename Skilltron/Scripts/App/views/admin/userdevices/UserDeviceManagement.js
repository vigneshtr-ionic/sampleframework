/**
 * Created by ragu on 11-01-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserDeviceManagement = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
     propTypes: {
         user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {};
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1- user device listing 2 - User selection widget
            restrictedUserDevices: [],
            currentPaginationIndex: 1,
            sortColumn: "",
            isDataLoading: true,
            totalCount: 0,
            userSelectedValues: [],
            userFilteredValues: {},
            updateKey: new Date().valueOf()
        }
    },

    componentDidMount: function () {
        this.getRestrictedUserDevicesOperation();
    },

    getRestrictedUserDevicesOperation: function () {
        var me = this;
        var getRestrictedUserDevicesOperation = new Heuristix.AjaxCaller({
            serviceUrl: this.getUserDevicesAnalyticsUrl(),
            callback: function (data) {
                var restrictedUserDevices = JSON.parse(data);
                me.setState({
                    loadingState: (restrictedUserDevices.totalCount === 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    restrictedUserDevices: restrictedUserDevices.userRestrictedDevices,
                    isDataLoading: false,
                    totalCount: restrictedUserDevices.totalCount
                });
            }
        });
        getRestrictedUserDevicesOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage;
                try
                {
                    switch (response.errorCode)
                    {
                        case "ACCESS-DENIED-MANAGE-USER-DEVICES":
                            errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                            break;
                        default:
                            errorMessage = S.getLocaleText("common.genericErrorMessage");
                            break;
                    }
                } catch (error)
                {
                    errorMessage = S.getLocaleText("common.genericErrorMessage");
                }
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY, 
                    isDataLoading: false
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
            }
        });
    },

    getUserDevicesAnalyticsUrl: function(){
        var url = Skilltron.app.AppHelper.getServerUrl("api/userdevices/getAllDeviceRestrictions");
        return "{0}?{1}".format(url, this.getUserDevicesAnalyticsQueryString());
    },

    getUserDevicesAnalyticsQueryString: function () {
        searchData = this.state.searchData || {};
        var limit = 25,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            params = {
                limit: limit,
                offset: offset,
                sortBy: this.state.sortColumn || "",
                order: this.state.sortOrder || Skilltron.model.SortOrder.ASC
            };

        params = Utils.extend(params, searchData);
        var queryString = Object
            .keys(params)
            .reduce(function (r, k) {
                if (typeof params[k] !== "undefined") {
                    r.push("{0}={1}".format(k, params[k]))
                }
                return r;
            }, [])
            .join('&');
        return queryString;
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", S.getLocaleText("admin.userDeviceManagement.fetchingMessage"), true);
    },

    showEmptyData: function () {
        return this.renderUserDeviceManagement();
    },

    showData: function () {
        return this.renderUserDeviceManagement();
    },

    renderUserDeviceManagement: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = this.renderUserDeviceList();
        } else if (this.state.viewState === 2) {
            toRender = this.renderSearchWidget();
        }
        return toRender;
    },

    onSearch: function (searchData) {
        this.setState({
            currentPaginationIndex: 1,
            searchData: searchData,
            isDataLoading: true
        }, ()=>{
            this.getRestrictedUserDevicesOperation(searchData);
        });
        
    },

    renderSearchWidget: function () {
        return <div className="col-xs-12 col-lg-offset-1 col-lg-10 user-admin-section">
            <SkilltronUI.util.UserSelectionWidget key={new Date().valueOf()}
                                                  ref="userListing"
                                                  user={this.props.user}
                                                  extraQueryParams={{
                                                      restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                      fromUserRestrictedDevices: true
                                                  }}
                                                  windowHeading={S.getLocaleText("admin.userDeviceManagement.tableTitle")}
                                                  proceedButtonLabel={this.proceedButtonLabel}
                                                  onProcessSelection={this.createDeviceRestrictionForSelectedUsers}
                                                  onCancel={this.onBack}/>
        </div>;
    },

    renderUserDeviceList: function () {
        var me = this;
        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("admin.common.userName"),
                cls: "break-long-text half-string-column",
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("admin.common.userFullName"),
                cls: "break-long-text ",
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "userId",
                name: S.getLocaleText("admin.userDeviceManagement.allowedDevicesColumnHeading"),
                renderer: function (data) {
                    var devicesForUser = data.restrictedDevices;
                    return (<SkilltronUI.view.admin.UserDeviceRow key={"{0}-devices".format(data.userId)}
                                                                  userId={data.userId}
                                                                  restrictedDevices={devicesForUser}
                                                                  onDeviceAdded={me.createDeviceRestrictionForUser}
                                                                  onDeviceRemoved={me.removeDeviceEntryFromDisplay}/>);
                },
                cls: "break-long-text",
                type: Skilltron.model.ColumnType.STRING
            }
        ];

        var myButtons = [
            <AppButton key="add-users-button"
                       buttonLabel={S.getLocaleText("admin.userDeviceManagement.addUsersButtonLabel")}
                       buttonIconCls="icon-add"
                       clickHandler={this.showUserSelection}/>
        ];

        return (
            <div className={"user-device-container"}>
                <div className={"user-device-header"}>
                    <div className={"user-device-instruction"}>
                        {S.getLocaleText("admin.userDeviceManagement.tableTitleForActiveUsers")}
                    </div>
                    <div className={"button-container"}>
                        <div className={"user-device-filter-container"}>
                            <SkilltronUI.util.UserSearchFilter
                                key={"user-device-filter-{0}".format(this.state.updateKey)}
                                onSearch={this.onSearch}
                                isSearchInProgress={this.state.isDataLoading}
                                isSearchFilterAsButton={true}
                                searchFilterLabel={S.getLocaleText("common.search")}
                                user={this.props.user}/>
                        </div>
                        {myButtons}
                    </div>
                </div>

                <SkilltronUI.util.SearchWidgetV2
                    key={new Date().valueOf()}
                    nonSelectable={true}
                    identifierColumn="userId"
                    rowsData={this.state.restrictedUserDevices}
                    columns={columns}
                    ctrCls="col-xs-10 col-xs-offset-1 user-device-list-container"
                    editable={false}
                    searchable={false}
                    sortable={false}
                    deletable={true}
                    hideBottomButtons={true}
                    isPagingNeeded={true}
                    pageSize={25}
                    onDelete={this.deleteUserRestriction}
                    sortColumn="userName"
                    onPageIndexChange={this.handlePageIndexChange}
                    pagingType={Skilltron.model.PagingType.NUMBERED}
                    isProcessing={this.state.isDataLoading}
                    onSortChange={this.handleSortChange}
                    serverSideSorting={true}
                    serverSidePaging={true}
                    totalCount={this.state.totalCount}
                    currentPaginationIndex ={this.state.currentPaginationIndex}/>
            </div>);
    },

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        this.setState({
            currentPaginationIndex: index || 1,
            isDataLoading: true
        }, function () {
            this.getRestrictedUserDevicesOperation();
        });
    },

    proceedButtonLabel: function (markedUserCount) {
        return S.getLocaleText("admin.userDeviceManagement.proceedButtonLabel").format(markedUserCount, (markedUserCount == 1) ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    showUserSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    onBack: function () {
        this.setState({
            viewState: 1
        });
    },

    createDeviceRestrictionForUser: function (userId) {
        var existingUser = this.state.restrictedUserDevices.find(function (user) {
            return user.userId == userId;
        });

        this.createRestrictionEntry([{
            userId: existingUser.userId,
            userName: existingUser.userName,
            userFullName: existingUser.userFullName
        }]);
    },

    createDeviceRestrictionForSelectedUsers: function (selectedUsers) {
        var usersToAdd = [];
        selectedUsers.forEach(function (user) {
            usersToAdd.push({
                userId: user.userId
            });
        });
        this.createRestrictionEntry(usersToAdd);               
    },

    createRestrictionEntry: function (usersToAdd) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.userDeviceManagement.addUserRestrictionInProgress")});
        var me = this;
        var createRestrictionEntryOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/userdevices/createDeviceRestrictionForUsers"),
            parameterString: JSON.stringify(usersToAdd),
            callback: function (data) {
                var userDeviceRestrictions = JSON.parse(data);
                userDeviceRestrictions.forEach(function (deviceEntry) {
                    me.updateDeviceId(deviceEntry);
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    isDataLoading: true
                }, function () {
                    me.getRestrictedUserDevicesOperation();
                })
            }
        });
        createRestrictionEntryOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage;
                try
                {
                    switch (response.errorCode)
                    {
                        case "ACCESS-DENIED-MANAGE-USER-DEVICES":
                            errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                            break;
                        default:
                            errorMessage = S.getLocaleText("common.genericErrorMessage");
                            break;
                    }
                } catch (error)
                {
                    errorMessage = S.getLocaleText("common.genericErrorMessage");
                }
                
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({ 
                    isDataLoading: false
                }
                );
                Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
            }
        });
    },

    updateDeviceId: function (restrictionData) {
        var existingDevices = this.state.restrictedUserDevices;
        var userToUpdate = existingDevices.find(function (user) {
            return user.userId == restrictionData.userId;
        });
        if (userToUpdate) {
            var deviceToUpdate = userToUpdate.restrictedDevices.find(function (device) {
                return device.deviceRestrictionId == restrictionData.restrictedDevices.deviceRestrictionId
            });
            if (deviceToUpdate) {
                deviceToUpdate.deviceId = restrictionData.restrictedDevices.deviceId;
            } else {
                userToUpdate.restrictedDevices.push(restrictionData.restrictedDevices[0]);
            }
        } else {
            existingDevices.push(restrictionData);
        }
        this.setState({
            restrictedUserDevices: existingDevices,
            viewState: 1,
            loadingState: (existingDevices.length == 0) ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    removeDeviceEntryFromDisplay: function (removedRestrictionEntry) {
        var existingUserDevices = this.state.restrictedUserDevices;
        var userDevices = existingUserDevices.find(function (userEntry) {
            return userEntry.userId === removedRestrictionEntry.userId;
        });

        // If user has more than one device allowed
        if (userDevices.restrictedDevices.length > 1) {
            var removedItem = userDevices.restrictedDevices.findAndRemove(function (device) {
                return device.deviceRestrictionId === removedRestrictionEntry.deviceRestrictionId;
            });

            if (removedItem) {
                this.setState({
                    restrictedUserDevices: existingUserDevices
                });
            }
        } else { 
            if(userDevices.restrictedDevices.length > 0){
                userDevices.restrictedDevices[0].deviceType = null;
                userDevices.restrictedDevices[0].userAgent = null;
                userDevices.restrictedDevices[0].deviceId = null;
            }
            
            this.setState({
                restrictedUserDevices: existingUserDevices,
                updateKey: new Date().valueOf()
            }, () =>{
                this.getRestrictedUserDevicesOperation();
            })
        }
    },

    deleteUserRestriction: function (userDevicesRestriction) {
        var me = this;
        var deleteRestrictionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/userdevices/removeAllUserDeviceRestrictions/{0}"
                .format(userDevicesRestriction.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);

                var existingUserDevices = me.state.restrictedUserDevices;
                var removed = existingUserDevices.findAndRemove(function (user) {
                    return user.userId === userDevicesRestriction.userId;
                });
                var isExistingUserDevicesEmpty = existingUserDevices.length === 0;
                var updatedKey = isExistingUserDevicesEmpty ? new Date().valueOf() : me.state.updateKey;
                if (removed) {
                    me.setState({
                        restrictedUserDevices: existingUserDevices,
                        isDataLoading: isExistingUserDevicesEmpty,
                        updateKey: updatedKey
                    }, function () {
                        if (isExistingUserDevicesEmpty) {
                            me.getRestrictedUserDevicesOperation();
                        }
                    });
                }

            }
        });
        deleteRestrictionOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage;
                try
                {
                    switch (response.errorCode)
                    {
                        case "ACCESS-DENIED-MANAGE-USER-DEVICES":
                            errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                            break;
                        default:
                            errorMessage = S.getLocaleText("common.genericErrorMessage");
                            break;
                    }
                } catch (error)
                {
                    errorMessage = S.getLocaleText("common.genericErrorMessage");
                }
                me.setState({
                    isDataLoading: false
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
            }
        });
    }

});
