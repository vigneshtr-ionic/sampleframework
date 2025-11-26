Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.CourseUserManagementView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        inBatchControlMode: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            inBatchControlMode: false
        };
    },

    getInitialState: function () {
        return {
            course: {},
            programId: null,
            isLeftPaneCollapsed: false,
            selectedCourseRoleForUserAddition: null,
            isBatchExpanded: false,
            showBatchDeleteConfirmation: false,
            currentDeletingBatchId: 0,
            batchToDelete: 0,
            batches: [],
            lessonsCount: 0,
            selectedBatchId: 0,
            fixedTopBarOpacity: 0,
            allCourseRoles: [],
            users: {},
            viewState: 1 // 1 - Default, 2 - User selection for course role, 3 - batch creation, 4 - batchdetails , 5 - courseEdit
        };
    },

    componentDidMount: function () {
        var me = this;
        var getCourseDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getCourseDetailsById/{0}/{1}/{2}"
                .format(this.props.courseId, this.props.userContext, this.props.inBatchControlMode)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var courseDetails = JSON.parse(data);

                // Setting user's course-level permissions
                var coursePermissionIds = courseDetails.userCourseRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(coursePermissionIds);

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    course: new Skilltron.model.Course(courseDetails.course),
                    programId: courseDetails.course.programId,
                    users: courseDetails.users || [],
                    allCourseRoles: courseDetails.allCourseRoles || [],
                    lessonsCount: courseDetails.lessonsCount,
                    batches: courseDetails.batches,
                    allBatchRoles: courseDetails.allBatchRoles
                }, function () {
                    if (me.props.inBatchControlMode && me.state.batches.length > 0) {
                        me.setState({
                            viewState: 4,
                            isBatchExpanded: true,
                            selectedBatchId: me.state.batches[0].batchId
                        });
                    }
                });
            }
        });

        getCourseDetailsOperation.submitRequest();
    },

    showEmptyData: function () {
        return false;
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("courseManagementView.fetchInProgress");
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar", message, true);
    },

    showData: function () {
        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() ||
            (Heuristix.support.isTablet() && (window.innerHeight > window.innerWidth)));

        var collarBtnCls = this.state.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";

        var fixedTopbar = "", rightPane = "";
        if (isMobileOrTabletPortrait) {
            var opacityStyle = {
                opacity: this.state.fixedTopBarOpacity
            };
            fixedTopbar = <div className="skill-name-fixed-top-bar" style={opacityStyle}>{this.state.course.name}</div>;
        }

        if (this.state.viewState === 1) {
            var message = S.getLocaleText("courseManagementView.instructionMessage");
            rightPane = (
                <SkilltronUI.util.EmptyDataView ctrCls="col-md-8 items-under-skill-ctr light-background"
                                                iconCls="icon-manage-group"
                                                displayMsg={message}/>);
        } else if (this.state.viewState === 2) {
            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {this.getUserListWidget()}
                </div>);
        } else if (this.state.viewState === 3) {
            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {this.showBatchCreationForm()}
                </div>);
        } else if (this.state.viewState === 4) {
            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {this.showBatchDetails()}
                </div>);
        } else if (this.state.viewState === 5) {
            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {this.showCourseEditForm()}
                </div>);
        }
    
        var ctrCls = "row v-span-viewport-below-top-bar skill-details course-user-management {0}"
            .format(this.state.isLeftPaneCollapsed ? "collapsed" : "");
        return (
            <div className={ctrCls}>
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.backToCourse}/>
                <div className="col-xs-12 col-md-4 skill-detail-container" ref="containerElement">
                    <AppButton buttonCls={"collapsable-collar hidden-xs " + collarBtnCls}
                               buttonIconCls="icon-next" clickHandler={this.toggleLeftPane}/>
                    {fixedTopbar}
                    <div className="skill-detail-wrapper">
                        <div className={"skill-details "}>
                        {this.getEditCourseButton()}
                            <SkilltronUI.util.SlickImage ctrCls="slidable-slick-image" imageUrl={this.state.course.getPosterImage()} />        
                            <div className={"skill-detail {0}".format(this.state.isLeftPaneCollapsed ? "hidden":"")}>
                                <div className="skill-name" title={this.state.course.name}>{this.state.course.name}</div>
                                <SkilltronUI.util.ScalarDisplay ctrCls="module-count" clsName="icon-lessons"
                                                                displayValue={this.state.lessonsCount}
                                                                caption={S.getLocaleText("common.lessons")}/>
                            </div>
                            <div className="gradient-overlay" />
                        </div>
                    </div>
                    {this.getCourseUserCategories()}
                </div>
                {rightPane}
            </div>);
    },

    getEditCourseButton: function () {
        var toRender = "";
        if (this.props.user.canAddSubjects()) {
            toRender = <AppButton buttonCls="course-edit-button" buttonIconCls="icon-edit"
                                  clickHandler={this.editCourse}/>;
        }
        return toRender;
    },

    getCourseUserCategories: function () {
        var courseRoleNames = this.state.allCourseRoles.map(function (courseRole) {
            return courseRole.roleName;
        });

        var courseRolesDisplay = "";
        if (!this.props.inBatchControlMode) {
            var canManageUsers = this.props.user.canEnrolUsersToCourse();
            courseRolesDisplay = (
                <SkilltronUI.util.CategorizedUserListingWidget userList={this.state.users}
                                                               categories={courseRoleNames}
                                                               categoryName="roleName"
                                                               canAdd={canManageUsers}
                                                               canDeleteUser={canManageUsers}
                                                               currentDeletingItem={this.state.currentDeletingItem}
                                                               canSelectUser={false}
                                                               onAddClicked={this.proceedToAddUsersUnderCourse}
                                                               userDeleteHandler={this.unmapUserFromCourse}
                    // userSelectHandler={this.showUserProfile} // making selectable false.
                                                               user={this.props.user}
                                                               userContext={this.props.userContext}/>);
        }

        return (
            <div className="user-mapping-container skill-tab-container">
                <div className="batch-user-roles-container">
                    {courseRolesDisplay}
                    {this.renderBatchesCategory()}
                </div>
            </div>);
    },

    editCourse: function () {
        this.setState({
            viewState: 5
        })
    },

    renderBatchesCategory: function () {
        var batchClickableCls = this.state.batches.length === 0 ? "not-clickable" : "",
            expandHandleCls = this.state.isBatchExpanded ? "expanded" : "",
            batchCategoryName = S.getLocaleText("common.batches"),
            handlerFn = this.state.batches.length === 0 ? Utils.emptyFn : this.toggleBatchesDisplay;

        var addBatchButton = "", canManageUsers = this.props.user.canEnrolUsersToCourse();
        if (!this.props.inBatchControlMode && canManageUsers) {
            addBatchButton = <AppButton buttonIconCls="icon-add2" buttonData={batchCategoryName}
                                        buttonCls="category-add-user pull-right hidden-xs hidden-sm"
                                        clickHandler={this.triggerAddBatchHandler}/>;
        }

        var batchListing = [];
        if (this.state.isBatchExpanded) {
            batchListing = this.state.batches.map(function (batch) {
                var batchCls = "batch-listing-item selectable", key = "batch_{0}".format(batch.batchId);
                if (this.state.selectedBatchId === batch.batchId) {
                    batchCls += " selected";
                }
                var deleteBatchButton = "";
                if (!this.props.inBatchControlMode && canManageUsers) {
                    deleteBatchButton = <AppButton buttonCls="user-delete-btn deletion-icon" buttonIconCls="icon-trash"
                                                   clickHandler={this.deleteBatch.bind(this, batch.batchId)}/>;
                }
                return (
                    <div className={batchCls} key={key} onClick={this.openBatchInformation.bind(this, batch.batchId)}>
                        <div className="batch-name">{batch.batchName}</div>
                        {deleteBatchButton}
                        {this.showBatchDeleteConfirmation(batch)}
                        {this.showBatchDeletingMessage(batch)}
                    </div>);
            }, this);
        }

        return (
            <div className="batch-listing categorized-user-listing">
                <div className={"category-item " + batchClickableCls} key="batchDetails" onClick={handlerFn}
                     data-category={batchCategoryName}>
                    <AppIcon ctrCls={"item-handle " + expandHandleCls} iconCls="icon-next"/>
                    <div className=" item-text">{"{0} ({1})".format(batchCategoryName, this.state.batches.length)}</div>
                    {addBatchButton}
                </div>
                {(this.state.isBatchExpanded) ? <div className="user-listing">{batchListing}</div> : ""}
            </div>);
    },

    showBatchDeleteConfirmation: function (batch) {
        var toDisplay = "";
        if (this.state.showBatchDeleteConfirmation && batch.batchId == this.state.batchToDelete) {
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedToBatchDeletion}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeleteBatch}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    proceedToBatchDeletion: function (e) {
        var batchIdToDelete = this.state.batchToDelete;
        var me = this;

        e.stopPropagation();
        this.setState({
            showBatchDeleteConfirmation: false,
            batchToDelete: 0,
            currentDeletingBatchId: batchIdToDelete
        }, function () {
            var deleteBatchOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/deleteBatch/{0}".format(batchIdToDelete)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);

                    var batches = me.state.batches;
                    var deletedBatch = batches.findAndRemove(function (b) {
                        return b.batchId === batchIdToDelete;
                    });
                    if (deletedBatch) {
                        me.setState({
                            viewState: me.state.selectedBatchId === batchIdToDelete ? 1 : me.state.viewState,
                            currentDeletingBatchId: 0,
                            batches: batches
                        });
                    }
                }
            });
            deleteBatchOperation.submitRequest();
        });
    },

    cancelDeleteBatch: function (e) {
        e.stopPropagation();
        this.setState({
            showBatchDeleteConfirmation: false,
            userToDelete: 0
        });
    },

    showBatchDeletingMessage: function (batch) {
        if (this.state.currentDeletingBatchId == 0 || batch.batchId != this.state.currentDeletingBatchId) {
            return "";
        }

        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="module-buttons-container">
                    <div
                        className="heading-text">{S.getLocaleText("courseManagementView.batches.deleteInProgress")}</div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    proceedToAddUsersUnderCourse: function (selectedCourseRoleName) {
        var chosenCourseRole = this.state.allCourseRoles.find(function (s) {
            return s.roleName === selectedCourseRoleName;
        });

        if (chosenCourseRole) {
            this.setState({
                viewState: 2,
                selectedCourseRoleForUserAddition: chosenCourseRole
            });
        }
    },

    getUserListWidget: function () {
        var getCourseParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getParticipantsByCourseRole/{0}/{1}"
                .format(this.props.courseId, this.state.selectedCourseRoleForUserAddition.roleName)),
            parameterString: JSON.stringify([])
        });

        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 full-height"
                                              ajaxOperation={getCourseParticipantsOperation}
                                              identifierColumn="userId"
                                              needHorizontalScroll={true}
                                              markDefaultSelectionAsReadonly={true}
                                              title={this.getSearchWidgetTitle}
                                              proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                              onProcessSelection={this.saveNewLearners}
                                              onCancel={this.backToListing}
                                              columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>;
    },

    showBatchCreationForm: function () {
        return (
            <SkilltronUI.view.courses.BatchCreationView courseId={this.props.courseId}
                                                        onCreate={this.addBatchToCourse}
                                                        onCancel={this.backToListing}/>);
    },

    showBatchDetails: function () {
        var batch = this.state.batches.find(function (batch) {
            return batch.batchId == this.state.selectedBatchId;
        }, this);

        var toRender;
        if (this.props.inBatchControlMode) {
            toRender = (
                <SkilltronUI.view.courses.BatchControlView ctrCls="batch-user-listing"
                                                           key={this.state.selectedBatchId}
                                                           courseId={this.props.courseId}
                                                           user={this.props.user}
                                                           allBatchRoles={this.state.allBatchRoles}
                                                           batchId={this.state.selectedBatchId}
                                                           batchName={batch.batchName}
                                                           onBatchUpdate={this.updateBatchInfoLocally}
                                                           closeHandler={this.backToListing}/>);
        } else {
            toRender = (
                <SkilltronUI.view.courses.BatchDetailsView ctrCls="batch-user-listing" key={this.state.selectedBatchId}
                                                           courseId={this.props.courseId}
                                                           user={this.props.user}
                                                           allBatchRoles={this.state.allBatchRoles}
                                                           batchId={this.state.selectedBatchId}
                                                           batchName={batch.batchName}
                                                           batchEndDate={batch.batchEndDate}
                                                           onBatchUpdate={this.updateBatchInfoLocally}
                                                           closeHandler={this.backToListing}/>);
        }

        return toRender;
    },

    showCourseEditForm: function () {
        return (
            <SkilltronUI.view.courses.CourseCreationHelper programId={this.state.programId}
                                                           userContext={this.props.userContext}
                                                           courseData={this.state.course} user={this.props.user}
                                                           onCreate={this.updateCourseDetails}
                                                           onCancel={this.backToListing}/>);
    },

    backToCourse: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.state.programId);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    updateCourseDetails: function (courseData) {
        this.setState({
            viewState: 1,
            course: courseData
        })
    },

    updateBatchInfoLocally: function (batchData) {
        var existingBatches = this.state.batches;
        var batchToUpdate = this.state.batches.find(function (batch) {
            return batch.batchId === batchData.batchId;
        });
        batchToUpdate.batchName = batchData.batchName;
        batchToUpdate.batchEndDate = batchData.batchEndDate;

        this.setState({
            batches: existingBatches
        });
    },

    addBatchToCourse: function (newBatchData) {
        var existingBatches = this.state.batches;
        existingBatches.push(newBatchData);

        // Take the user to the UI for the newly added batch
        this.setState({
            viewState: 4,
            batches: existingBatches,
            selectedBatchId: newBatchData.batchId
        });
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            selectedBatchId: 0
        });
    },

    openBatchInformation: function (batchId) {
        this.setState({
            viewState: 4,
            selectedBatchId: batchId
        });
    },

    deleteBatch: function (batchId, e) {
        e.stopPropagation();
        this.setState({
            batchToDelete: batchId,
            showBatchDeleteConfirmation: true
        });
    },

    saveNewLearners: function (selectedLearners) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.courseUsers.additionInProgress").format(selectedLearners.length)
        });

        var me = this,
            newLearnerIds = selectedLearners.map(function (learner) {
                return parseInt(learner.data.userId);
            });
        var learnersToAdd = {
            courseId: this.props.courseId,
            userIds: newLearnerIds,
            userContext: this.state.selectedCourseRoleForUserAddition.contextId,
            userRoleName: this.state.selectedCourseRoleForUserAddition.roleName
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/mapUserstoCourse"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result.usersList) {
                    me.setState({
                        viewState: 1,
                        selectedSkillRoleForUserAddition: null,
                        users: result.usersList
                    });
                }
            }
        });
        saveNewLearnersOperation.submitRequest();
    },

    toggleBatchesDisplay: function () {
        this.setState({
            isBatchExpanded: !this.state.isBatchExpanded
        });
    },

    toggleLeftPane: function () {
        this.setState({isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed});
    },

    triggerAddBatchHandler: function (e) {
        e.stopPropagation();
        if (this.state.viewState === 3) {
            return;
        }
        this.setState({
            viewState: 3
        });
    },

    unmapUserFromCourse: function (onDelete , user) {
        this.setState({
            currentDeletingItem: user
        });

        var me = this;
        var removeUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/unmapParticipantFromCourse/{0}/{1}"
                .format(this.props.courseId, user.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data), users = me.state.users;
                var unmappedUser = users.findAndRemove(function (cUser) {
                    return cUser.userId == user.userId;
                });
                if (unmappedUser) {
                    me.setState({
                        users: users,
                        currentDeletingItem: null
                    });
                }
            }
        });
        removeUserOperation.submitRequest();
    }
});
