Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentGradeUserListing = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool,
        onDone: React.PropTypes.func,
        activityTitle: React.PropTypes.string,
        removeAnalyticsView: React.PropTypes.func,
        assignmentId: React.PropTypes.number.isRequired,
        userCategoryViewState: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            removeAnalyticsView: Utils.emptyFn,
            activityTitle: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - assignment response (user lising ) & 2 - selected student response detail view
            userCategoryViewState: this.props.userCategoryViewState, // this corresponds to category
            // (not-started,in-progress,started-and-graded)
            isAnyAssignmentStatusCategorySelected: (this.props.userCategoryViewState !== null),
            currentBatchId: this.props.assignmentData.getDefaultBatch(),
            userDefinedFieldCollection: [],
            appliedUserDefinedFieldId: 0,
            appliedUserDefinedFieldValue: S.getLocaleText("assignmentView.gradeListing.anyValueLabel"),
            filteredUserListing: [],
            selectedUserIds: [],
            categories: this.getInitialCategories(),
            isClickEnabled: true,
            isAttachmentsAvailable: false,
            exportType: null
        };
    },

    componentDidMount: function () {
        this.fetchAssignmentSubmissionCount();
        Skilltron.app.LiveSessionsHelper.bind("corpFlow:liveClassActivitySubmitted", this.fetchAssignmentSubmissionCount);
    },
    componentWillUnmount: function () {
        Skilltron.app.LiveSessionsHelper.unbind("corpFlow:liveClassActivitySubmitted", this.fetchAssignmentSubmissionCount);
    },
    fetchAssignmentSubmissionCount: function (onComplete) {
        var me = this;
        var getAssignmentSubmissionsCount = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentSubmissionsCount?assignmentId={0}&batchId={1}"
                .format(me.props.assignmentId, me.state.currentBatchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var categoryCounts = JSON.parse(data);

                var categories = [].concat(me.state.categories);
                categories.forEach(function (category) {
                    var foundCategory = categoryCounts.find(function (categoryCount) {
                        return category.key === categoryCount.participantStatus
                    });
                    category.count = foundCategory ? foundCategory.statusCount : 0;
                });
                var submittedCount = categoryCounts.filter(function (category) {
                   return category.participantStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED
                       || category.participantStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED
                       || category.participantStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED
                       || category.participantStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED
                       || category.participantStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED_BY_MANAGER;
                });
                me.setState({
                    categories: categories,
                    isAttachmentsAvailable: categoryCounts[0].attachmentCount > 0 && submittedCount.length > 0,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    if (onComplete) {
                        onComplete.call(me);
                    }
                });
            }
        });
        getAssignmentSubmissionsCount.submitRequest();
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-all-modules"
                                            displayMsg={S.getLocaleText("assignmentView.gradeListing.fetchingMessage")}/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-all-modules"
                                            displayMsg={S.getLocaleText("assignmentView.gradeListing.noParticipantAssigned")}/>);
    },

    showData: function () {
        if (this.state.viewState === 1) {
            return this.renderUserList();
        } else {
            var usersBySubmissionStatus = this.state.filteredUserListing.groupBy(function (item) {
                return item.status;
            });

            var remainingStudentToBeReviewed = usersBySubmissionStatus.find(function (categoryItem) {
                return (parseInt(categoryItem.key) === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED || parseInt(categoryItem.key) === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED);
            });

            return <SkilltronUI.view.assignment.AssignmentGradingForUser userToGrade={this.state.userToGrade}
                                                                         key={this.state.userToGrade.userId}
                                                                         assignmentData={this.props.assignmentData}
                                                                         ctrCls={this.props.ctrCls}
                                                                         onCancel={this.exitGradingView}
                                                                         user={this.props.user}
                                                                         isLearner={this.props.isLearner}
                                                                         selectedCategoryUserIdCollection={this.state.selectedUserIds}
                                                                         userListing={this.state.filteredUserListing}
                                                                         onSelectionUser={this.displayAssignmentForUser}
                                                                         onAttachmentSelection={this.props.onAttachmentSelection}
                                                                         onAttachmentCancel={this.props.onAttachmentCancel}
                                                                         onLearnerRetakeAssignment={this.moveLearnerToInprogress}
                                                                         assignmentId={this.props.assignmentId}
                                                                         isAnyOtherStudentAvailableForGrading={remainingStudentToBeReviewed && remainingStudentToBeReviewed.values.length > 0}/>;
        }
    },

    setSelectedUserIds: function (userIds) {
        this.setState({
            selectedUserIds: userIds
        });
    },

    exitGradingView: function (toRefreshEntireListing) {
        var takeUserToGraded = function () {
            var userCategoryViewState;
            if (this.props.assignmentData.isGradingAllowed()) {
                userCategoryViewState = Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED;
            } else {
                userCategoryViewState = Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED;
            }
            this.setState({
                viewState: 1,
                userCategoryViewState: userCategoryViewState
            });
        };

        if (toRefreshEntireListing === true || this.toRefreshEntireListing === true) {
            this.fetchAssignmentSubmissionCount(function () {
                this.toRefreshEntireListing = false;
                takeUserToGraded.call(this);
            });
            return;
        }

        var isUserPresentInSelection = this.state.selectedUserIds.length > 0;
        if (!isUserPresentInSelection) { // if previously selected user category is empty then select below category as active
            takeUserToGraded.call(this);
        } else {
            this.setState({
                viewState: 1
            });
        }

    },

    renderCategoryItem: function (category) {
        var categoryClickDisabled = category.count > 0 ? "" : "category-click-disabled";
        var categoryClickHandler = categoryClickDisabled || !this.state.isClickEnabled ? Utils.emptyFn : this.changeSelectedUserCategory.bind(this, parseInt(category.key));
        var activeTabCls = this.state.userCategoryViewState === category.key ? "active-tab" : "";
        var totalUserCount = this.getTotalCount();
        return (
            <div key={category.key} onClick={categoryClickHandler}
                 className={"category-header-item {0} {1} {2}".format(categoryClickDisabled, activeTabCls, category.colorCls)}>
                <div className="summary-text text-uppercase">{category.label}</div>
                <div className="progress-bar-container">
                    <div className="completed-indicator"
                         style={{flex: '{0}'.format((category.count > 0) ? category.count / totalUserCount : 0)}}
                    >
                    </div>
                    <div
                        className={"completed-label {0} {1}".format(category.colorCls, (category.count > 99 ? "three-digit" : ""))}>{category.count}</div>
                </div>
            </div>);
    },

    getTotalCount: function () {
        var total = 0;
        this.state.categories.forEach(function (category) {
            total += category.count;
        });
        return total;
    },

    renderUserList: function () {

        var usersBySubmissionStatus = this.state.filteredUserListing.groupBy(function (item) {
            return item.status;
        });

        var remainingStudentToBeReviewed = usersBySubmissionStatus.find(function (categoryItem) {
            return (parseInt(categoryItem.key) === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED || parseInt(categoryItem.key) === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED);
        });

        var categoryItems = this.renderItemCategories();
        var selectedUserCategory = this.state.userCategoryViewState;
        var categoryDetailsContainer = null;
        if (this.state.isAnyAssignmentStatusCategorySelected && selectedUserCategory != null) {
            var categoryCount = this.getCountOfCategory(selectedUserCategory);
            categoryDetailsContainer = (
                <SkilltronUI.view.assignment.AssignmentParticipantListing
                    assignmentData={this.props.assignmentData}
                    user={this.props.user}
                    isLearner={this.props.isLearner}
                    displayAssignmentForUser={this.displayAssignmentForUser}
                    userCategoryView={this.state.userCategoryViewState}
                    selectedCategoryCount={categoryCount}
                    removeAssignmentStatusCategoryView={this.removeAssignmentStatusCategoryView}
                    assignmentId={this.props.assignmentId}
                    setSelectedUserIds={this.setSelectedUserIds}
                    enableClick={this.enableClick}
                    updateUserListingOnParent={this.updateUserListingOnParent}
                />
            );
        }
        var dropDownObject = "";
        var assignmentBatchTitle = S.getLocaleText("assignmentView.gradeListing.submissionsForActivityTitle").format(this.props.activityTitle);
        var batchOptions = this.props.assignmentData.getLaunchedBatchDetails();

        if (batchOptions.length > 1) {
            var optionRenderer = function (dropdownItem) {
                return (
                    <div className="user-context-item hidden-xs">
                        <div className="item-text text-uppercase">{dropdownItem.batchName}</div>
                    </div>);
            };
            var selectedBatchIndex = batchOptions.findIndex(function (item) {
                return item.batchId === this.state.currentBatchId;
            }, this);
            dropDownObject = (<SkilltronUI.util.Dropdown onSelect={this.triggerBatchChange}
                                                         defaultItemIndex={selectedBatchIndex}
                                                         valueRenderFunction={optionRenderer} items={batchOptions}/>);
        } else {
            assignmentBatchTitle = S.getLocaleText("assignmentView.gradeListing.submissionsForBatchName").format(batchOptions[0]?.batchName);
        }

        if (remainingStudentToBeReviewed && remainingStudentToBeReviewed.values.length > 0) {
            if (categoryDetailsContainer === null) {
                categoryItems.push(
                    <AppButton buttonLabel={S.getLocaleText("assignmentView.gradeListing.reviewGradeButtonLabel")}
                               key="review"
                               buttonData={remainingStudentToBeReviewed.values[0]}
                               buttonIconCls="icon-review-grade"
                               clickHandler={this.displayFirstUnGradedUser}
                               buttonCls="review-button text-uppercase"/>
                );
            }
        }

        var isDownloadingResponses = this.state.isDownloading
            && this.state.exportType === Skilltron.model.assignment.AssignmentUserGrading.ExportTypes.RESPONSES;

        return (
            <div
                className={"assignment-analytics-v2 assignment-view-v2 col-lg-10 col-lg-offset-1 " + this.props.ctrCls}>
                {/* COMMENTING AS THIS TITLE DISPLAY IS NOT USEFUL FOR CORP FLOW
                <div className="assignment-batch-title">
                    <div className="summary-text">
                        {assignmentBatchTitle}
                    </div>
                    {dropDownObject}
                </div> */}
                <div className="responses-segregrated-view">
                    <div className="category-header">
                        {categoryItems}
                    </div>
                    {categoryDetailsContainer}
                </div>
                <div className="button-container">
                    {!this.props.user.isK12Segment() ? <AppButton
                        buttonLabel={isDownloadingResponses ? "common.exporting" : S.getLocaleText("assignmentView.gradeListing.exportSubmissionsButtonLabel")}
                        clickHandler={this.exportToExcel} buttonIconCls="icon-download"
                        buttonCls={"secondary-button export-submissions-btn"}
                        disabled={isDownloadingResponses}/> : ""}
                    {this.renderDownloadAttachmentButton()}
                </div>
            </div>
        );
    },

    renderDownloadAttachmentButton: function () {
        const {isDownloading, exportType, isAttachmentsAvailable} = this.state;
        const {assignmentData} = this.props;
        const isDownloadingAttachments = isDownloading && exportType === Skilltron.model.assignment.AssignmentUserGrading.ExportTypes.ATTACHMENTS;
        const isAttachmentAllowed = assignmentData.isAttachmentAllowed() || assignmentData.isWebcamAllowed()
        if (isAttachmentAllowed && isAttachmentsAvailable) {
            return (
                <AppButton
                    buttonLabel={isDownloadingAttachments ? "common.downloading" : S.getLocaleText("assignmentView.gradeListing.downloadAllAttachments")}
                    clickHandler={this.exportAllAttachments}
                    buttonIconCls="icon-download"
                    buttonCls={"secondary-button export-submissions-btn"}
                    disabled={isDownloadingAttachments}/>
            )
        }
    },

    exportAllAttachments: function () {
        if (Skilltron.app.AppHelper.validateEmail(this.props.user.email)) {
            var me = this;
            this.setState({
                isDownloading: true,
                exportType: Skilltron.model.assignment.AssignmentUserGrading.ExportTypes.ATTACHMENTS
            }, function () {
                var downloadAllAttachmentsRequest = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/sendAttachmentMail?assignmentId={0}"
                        .format(this.props.assignmentId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (responseText) {
                        me.setState({
                            isDownloading: false
                        }, function () {
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("assignmentView.gradeListing.downloadAlertMessage")
                            });
                        });
                    }
                });
                downloadAllAttachmentsRequest.submitRequest();
            });
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("assignmentView.gradeListing.emailValidationMessage")
            });
        }
    },

    updateUserListingOnParent: function (userListing) {
        this.setState({
            filteredUserListing: userListing
        });
    },
    enableClick: function (isClickEnabled) {
        this.setState({
            isClickEnabled: isClickEnabled
        });
    },

    renderItemCategories: function () {
        var itemCategories = this.state.categories.map(function (category) {
            return this.renderCategoryItem(category);
        }, this);
        return itemCategories;
    },

    getInitialCategories: function () {
        var defaultCategories = [
            {
                key: Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED,
                label: S.getLocaleText("assignmentView.gradeListing.notStarted"),
                count: 0,
                colorCls: "not-started"
            },
            {
                key: Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS,
                label: S.getLocaleText("assignmentView.gradeListing.user.inProgress"),
                colorCls: "in-progress",
                count: 0
            }
        ];

        var submittedCategories = [];
        if (this.props.assignmentData.isGradingAllowed()) {
            submittedCategories = [
                {
                    key: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED,
                    label:  S.getLocaleText("assignmentView.gradeListing.user.submitAndGradedByYou"), 
                    colorCls: "submitted-and-graded",
                    count: 0
                },
                {
                    key: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED,
                    label: S.getLocaleText("assignmentView.gradeListing.user.submitAndNotGradedByYou"),
                    colorCls: "submitted-and-not-graded",
                    count: 0
                }
            ]
        } else {
            submittedCategories = [
                {
                    key: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED,
                    label: S.getLocaleText("assignmentView.gradeListing.user.submitAndViewedByYou"),
                    colorCls: "submitted-and-graded",
                    count: 0
                },
                {
                    key: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED,
                    label: S.getLocaleText("assignmentView.gradeListing.user.submitAndNotViewedByYou"),
                    colorCls: "submitted-and-not-graded",
                    count: 0
                }
            ]
        }
        return defaultCategories.concat(submittedCategories);
    },


    getCountOfCategory: function (categoryKey) {
        var currentCategory = this.state.categories.find(function (category) {
            return category.key === categoryKey
        });

        return currentCategory.count;

    },

    getUserdefinedFieldsDropdown: function () {
        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item hidden-xs">
                    <div className="item-text">{dropdownItem.fieldName}</div>
                </div>);
        };
        var fieldOptions = this.state.userDefinedFieldCollection.map(function (item) {
            return ({
                fieldId: item.fieldId,
                fieldName: item.fieldName
            });
        });
        fieldOptions.splice(0, 0, {fieldId: 0, fieldName: S.getLocaleText("assignmentView.gradeListing.noneLabel")});
        var selectedFieldIndex = fieldOptions.findIndex(function (item) {
            return item.fieldId === this.state.appliedUserDefinedFieldId;
        }, this);
        var dropDownObject = (
            <SkilltronUI.util.Dropdown
                onSelect={this.selectUserdefinedFieldValue}
                defaultItemIndex={selectedFieldIndex}
                valueRenderFunction={optionRenderer}
                items={fieldOptions}/>
        );
        var valueDropdown = (this.state.appliedUserDefinedFieldId === 0) ? "" : this.getAppliedUserDefinedFieldValues();
        if (this.state.appliedUserDefinedFieldId === 0) {
            return (<div className="filter-container">Refine by {dropDownObject}</div>);
        } else {
            return (<div className="filter-container">Refine by {dropDownObject} as {valueDropdown}</div>);
        }
    },

    getAppliedUserDefinedFieldValues: function () {
        if (this.state.appliedUserDefinedFieldId === 0) {
            return;
        }

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item hidden-xs">
                    <div className="item-text">{dropdownItem.value}</div>
                </div>);
        };
        var appliedUserDefinedFieldObject = this.state.userDefinedFieldCollection.find(function (item) {
            return (item.fieldId === this.state.appliedUserDefinedFieldId);
        }, this);
        var fieldOptions = appliedUserDefinedFieldObject.values.map(function (item) {
            return {value: item};
        });
        fieldOptions.splice(0, 0, {value: S.getLocaleText("assignmentView.gradeListing.anyValueLabel")});
        var selectedFieldIndex = fieldOptions.findIndex(function (item) {
            return item.value === this.state.appliedUserDefinedFieldValue;
        }, this);
        var dropDownObject = (
            <SkilltronUI.util.Dropdown
                key={new Date().valueOf()}
                onSelect={this.selectUserdefinedFieldSelectedOption}
                defaultItemIndex={selectedFieldIndex}
                valueRenderFunction={optionRenderer}
                items={fieldOptions}/>
        );
        return dropDownObject;
    },
    selectUserdefinedFieldSelectedOption: function (selectedOption, e) {
        if (this.state.appliedUserDefinedFieldValue !== selectedOption.value) {
            var filteredUsers = [];
            // get all users which satisfy this selected value;
            if (selectedOption.value === S.getLocaleText("assignmentView.gradeListing.anyValueLabel")) {
                filteredUsers = this.state.userListing;
            } else {

                var selectedField = this.state.userDefinedFieldCollection.find(function (item) {
                    return (this.state.appliedUserDefinedFieldId === item.fieldId);
                }, this);
                var formatedFieldKey = Skilltron.model.UserDefinedField.getFormattedFieldKey(selectedField.fieldName);

                filteredUsers = this.state.userListing.filter(function (userItem) {
                    return (userItem[formatedFieldKey] === selectedOption.value);
                    // var selectedFieldItem = userItem.metadataValues.find(function(fieldItem){
                    //     return (fieldItem.fieldId === this.state.appliedUserDefinedFieldId);
                    // },this);
                    // return (selectedFieldItem.fieldValue === selectedOption.value);
                }, this);
            }
            if (filteredUsers.length === 0) {
                this.setState({
                    appliedUserDefinedFieldValue: selectedOption.value,
                    filteredUserListing: filteredUsers,
                    isAnyAssignmentStatusCategorySelected: false
                });
            } else {
                this.setState({appliedUserDefinedFieldValue: selectedOption.value, filteredUserListing: filteredUsers});
            }
        }
    },
    selectUserdefinedFieldValue: function (selectedOption, e) {
        if (this.state.appliedUserDefinedFieldId !== selectedOption.fieldId) {
            this.setState({
                appliedUserDefinedFieldId: selectedOption.fieldId,
                appliedUserDefinedFieldValue: S.getLocaleText("assignmentView.gradeListing.anyValueLabel"),
                filteredUserListing: this.state.userListing
            })
        }
    },

    displayFirstUnGradedUser: function (e, user) {
        this.displayAssignmentForUser(user);
    },
    changeSelectedUserCategory: function (categoryKey) {
        this.setState({isAnyAssignmentStatusCategorySelected: true, userCategoryViewState: categoryKey});
    },
    removeAssignmentStatusCategoryView: function () {
        this.setState({isAnyAssignmentStatusCategorySelected: false});
    },

    displayAssignmentForUser: function (user, toRefreshEntireListing) {
        if (!user) {
            return;
        }
        var me = this;
        const {userCategoryViewState, categories} = me.state;
        let updatedCategories;
        me.toRefreshEntireListing = toRefreshEntireListing === true;

        if(me.toRefreshEntireListing)
        {
            var gradedKey = this.props.assignmentData.isGradingAllowed()?
                                        Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED:
                                        Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED;
            updatedCategories = me.updateCategoriesCount(categories,userCategoryViewState,gradedKey);
        }
        me.setState({
            viewState: 2,
            userToGrade: user,
            categories: updatedCategories || categories
        });
    },

    triggerBatchChange: function (selectedOption, e) {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            userCategoryViewState: Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED,
            isAnyAssignmentStatusCategorySelected: false,
            currentBatchId: selectedOption.batchId
        }, function () {
            this.fetchAssignmentSubmissionCount();
        });
    },

    viewAssignmentAnalytics: function (e, batchId) {
        // network call for getting user info
        var me = this;

        var isGradingAllowed = this.props.assignmentData.isGradingAllowed();
        var getParticipantDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentAnalytics/{0}/{1}"
                .format(this.props.assignmentId, batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var analyticsData = JSON.parse(responseText), userListing = [];
                analyticsData.users.forEach(function (item) {
                    item.isGradingAllowed = isGradingAllowed;
                    userListing.push(new Skilltron.model.assignment.AssignmentUserGrading(item));
                });
                me.setState({
                    loadingState: analyticsData.users.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    userListing: userListing,
                    filteredUserListing: [].concat(userListing)
                });
            }
        });
        getParticipantDetails.submitRequest();
    },
    updateCategoriesCount: function(categories, userSelectedCategory, categoryToUpdate)
    {
        return categories.reduce(function (accumulator, currentObject) {
            if((currentObject.key === userSelectedCategory) && currentObject.count>0)
                {
                    currentObject.count--;
                }
            else if(currentObject.key === categoryToUpdate)
                {
                    currentObject.count++;
                }
            accumulator.push(currentObject)
            return accumulator
        },[])
    },
    moveLearnerToInprogress: function (learnerId) {
        var me = this;
        const {userCategoryViewState,categories} = me.state;

        let updatedCategories = me.updateCategoriesCount(categories,userCategoryViewState,Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS);

        me.setState({
            categories: updatedCategories,
            viewState: 1,
            userCategoryViewState: Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS
        });

        // to-do update activity completion analytics
        Skilltron.app.AppHelper.fire("appflow:assignmentReopen", this.props.assignmentId, this.state.currentBatchId);
    },

    exportToExcel: function () {
        this.setState({
            exportType: Skilltron.model.assignment.AssignmentUserGrading.ExportTypes.RESPONSES
        }, function () {
            var request = Utils.extend({});
            request.workSheetName = "UserResponse";
            request.summary = {};
            request.timezoneOffsetInMins = new Date().getTimezoneOffset();
            request.fileName = "{0}-User-Submissions-{1}.xlsx".format(this.props.activityTitle, moment().format('YYYY-MM-DD'));
            request.assignmentId = this.props.assignmentId;
            this.getExcelExport("exportAssignmentParticipantResponse", request);
        });
    }

});
