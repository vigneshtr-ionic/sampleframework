Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentGradingForUser = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool,
        onDone: React.PropTypes.func,
        onSelectionUser: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        userToGrade: React.PropTypes.object,
        userListing: React.PropTypes.array,
        selectedCategoryUserIdCollection: React.PropTypes.array,
        inProgressIds: React.PropTypes.array,
        onAttachmentSelection: React.PropTypes.func,
        onAttachmentCancel: React.PropTypes.func,
        isAnyOtherStudentAvailableForGrading: React.PropTypes.bool,
        onLearnerRetakeAssignment: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            onSelectionUser: Utils.emptyFn,
            activityTitle: "",
            selectedCategoryUserIdCollection: [],
            userListing: [],
            inProgressIds: [],
            onAttachmentSelection: Utils.emptyFn,
            onAttachmentCancel: Utils.emptyFn,
            isAnyOtherStudentAvailableForGrading: false,
            onLearnerRetakeAssignment: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            userGrade: this.props.userToGrade.getUserGrade(this.props.assignmentData.getQuestionId(0)),
            userComment: this.props.userToGrade.getUserComment(this.props.assignmentData.getQuestionId(0)),
            usersRubricGrades: this.props.userToGrade.getUserGradedRubrics(this.props.assignmentData.getQuestionId(0)) || [],
            isCompactUserListingVisible: false,
            isCommentEdittable: false,
            learnerQuestionIndex: 0,
            isGradingInputVisible: false,
            showGradingRubrics: false,
            questionRubrics: [],
            rubricsKey: new Date().valueOf(),
            selectedAttachmentNumber: 0,
            feedbackAttachments: [],
            seenQuestionsIndex : {},
        };
    },

    render: function () {
        var isUserGraded = this.props.userToGrade.isUserGraded(),
            questionsLength = this.props.assignmentData.getTotalNumbersOfQuestion();

        var saveOrNextButton = "";
        if (!isUserGraded || this.state.isCommentEdittable) {
            var buttonLabel = S.getLocaleText("assignmentView.gradeListing.user.saveExitButtonLabel");
            this.props.userListing.every(function (userItem) {
                if (userItem.didUserSubmitResponse()) {
                    if (!userItem.isUserGraded() && userItem !== this.props.userToGrade) {
                        buttonLabel = S.getLocaleText("assignmentView.gradeListing.user.saveNextButtonLabel");
                        return false; // to break loop
                    }
                }
                return true;
            }, this);

            // Only if all questions are graded enable the Save button for grading
            var gradeCollection = [];
            for (var questionIndex = 0; questionIndex < questionsLength; questionIndex++) {
                var questionId = this.props.assignmentData.getQuestionId(questionIndex);
                var userGrade = {
                    grade: this.props.userToGrade.getUserGrade(questionId),
                    comment: this.props.userToGrade.getUserComment(questionId)
                };
                if (this.props.assignmentData.isGradingAllowed()) {
                    // check for grade value in all questions
                    if (questionIndex === this.state.learnerQuestionIndex) {
                        gradeCollection.push(this.state.userGrade !== null);
                    } else {
                        gradeCollection.push(userGrade.grade !== null);
                    }
                } else {
                    gradeCollection.push(this.state.seenQuestionsIndex[questionIndex] || false);
                    //dis-allow skillmaster without evaluator permission to save on nongraded assessment
                    gradeCollection.push(this.props.assignmentData.isModuleAuthor(this.props.user.userId) && !this.props.assignmentData.isGradingAllowed());
                }
            }


            var isNegativePresent = gradeCollection.findIndex(function (item) {
                return !item;
            });
            var isGradingComplete = (isNegativePresent === -1) ;
            saveOrNextButton = (
                <div className="save-exit-btn-container">
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("assignmentView.gradeListing.user.submitAndExitToolTipButtonLabel")}
                        position={"top"}
                        ctrCls={"black-tooltip"}
                        hideTooltip={isGradingComplete}
                    >
                        <AppButton
                            buttonLabel={buttonLabel}
                            buttonCls="action"
                            clickHandler={this.getUpdatedGradeValueAndSave}
                            disabled={!isGradingComplete}
                            buttonIconCls="icon-save"
                        />
                    </SkilltronUI.util.Tooltip>
                </div>
            );
        } else {
            var currentUserIndex = this.props.selectedCategoryUserIdCollection.findIndex(function (participantUserId) {
                return this.props.userToGrade.userId === participantUserId;
            }, this);

            var buttonLabel = S.getLocaleText("assignmentView.gradeListing.user.nextSubmissionLabel");
            if (currentUserIndex + 1 === this.props.selectedCategoryUserIdCollection.length) {
                buttonLabel = S.getLocaleText("common.exitButton");
            }
            saveOrNextButton = (
                <AppButton buttonLabel={buttonLabel} buttonCls="next-submission-btn" clickHandler={this.displayNextUser}
                           buttonIconCls="icon-close-delete"/>);
        }

        var retakeAssignmentButton = "";
        if (!this.props.userToGrade.isUserInProgress()) {
            retakeAssignmentButton = (
                <AppButton clickHandler={this.retakeAssignment}
                           buttonLabel={S.getLocaleText("assignmentView.gradeListing.user.reopenLabel")}
                           buttonIconCls="icon-edit" buttonCls="secondary-button edit-button"/>
            );
        }

        var learnerAttachmentView = "", feedbackAttachmentView = "", 
            learnerAssignmentCls = "", ctrCls = this.props.ctrCls,
            gradingToggleCls = "col-lg-offset-1 col-lg-10";
        if (this.refs.learnerAssignment) {
            // accessing and displaying attachment from LearnerAssignmentActivityView component
            learnerAttachmentView = this.refs.learnerAssignment.renderAttachmentView(false);
            if (learnerAttachmentView !== "") {
                learnerAssignmentCls = "col-xs-6";
                ctrCls += " attachment-opened";
                gradingToggleCls = "col-xs-12";
            }
        } 
        
        feedbackAttachmentView = this.renderAttachmentView();
        if(feedbackAttachmentView){
            ctrCls += " attachment-opened feedback-attachment";
        }

        var gradeSection = "";
        if (this.state.isGradingInputVisible /* && can I grade or is this my grade*/) {
            var gradingContainer = "";
            var currentQuestionId = this.props.assignmentData.getQuestionId(this.state.learnerQuestionIndex);
            var isRubricsGrading = this.props.assignmentData.getIsRubricsGrading(this.state.learnerQuestionIndex);
            if (this.props.assignmentData.isGradingAllowed()) {
                gradingContainer = (
                    <div className="col-lg-offset-1 col-lg-10 grading-section">
                    <span className="grade-text-ctr">
                        {S.getLocaleText("assignmentView.gradeListing.user.gradeLabel").format(this.props.assignmentData.getMaxPointsForQuestion(this.state.learnerQuestionIndex))}
                        <AppIcon iconCls="icon-required-field" ctrCls="required-field-icon"/>
                    </span>
                        <div className="grading-input">
                            <input type="text" className=" text-center allowed-marks-input"
                                   value={(this.state.userGrade === null) ? "" : this.state.userGrade}
                                   readOnly={(isUserGraded && !this.state.isCommentEdittable) || isRubricsGrading}
                                   onBlur={this.validateGradeValue}
                                   onChange={this.onGradingUpdated}/>
                            {isRubricsGrading ?
                                <SkilltronUI.view.assignment.AssignmentRubricsView key={this.state.rubricsKey}
                                                                                   assignmentData={this.props.assignmentData}
                                                                                   questionIndex={this.state.learnerQuestionIndex}
                                                                                   isLearnerView={false}
                                                                                   isTrainerGrading={true}
                                                                                   user={this.props.user}
                                                                                   isUserGraded={isUserGraded}
                                                                                   usersRubricGrades={this.state.usersRubricGrades}
                                                                                   headerLbl={isUserGraded ? S.getLocaleText("assignmentView.gradingProvidedFor").format(this.props.userToGrade.getUserFullName()) : S.getLocaleText("assignmentView.youAreGrading").format(this.props.userToGrade.getUserFullName())}
                                                                                   btnLbl={isUserGraded ? S.getLocaleText("assignmentView.viewGradedRubrics") : S.getLocaleText("assignmentView.gradebyRubrics")}
                                                                                   onRubricsUpdate={this.saveUserRubrics}
                                /> : ""}
                            {!this.state.userGrade || parseFloat(this.state.userGrade) === 0 ? "" :
                                <SkilltronUI.view.ActivityCompletionProgressBar
                                    completionCount={(this.state.userGrade === null) ? 0 : parseFloat(this.state.userGrade)}
                                    totalCount={parseFloat(this.props.assignmentData.getMaxPointsForQuestion(this.state.learnerQuestionIndex))}
                                    identifier={"" + currentQuestionId}/>
                            }
                        </div>
                    </div>
                );
            }

            var editCommentButton = "";
            if (isUserGraded /* && is this my grade*/) {
                editCommentButton = (
                    <AppButton clickHandler={this.enableEditModeForComment}
                               buttonIconCls="icon-edit" buttonCls="edit-button"/>
                );
            }

            gradeSection = <div className={"comment-grade-container " + gradingToggleCls}>
                <div className="comment-grade-section data-input-form">
                    <Scrollbars>
                        {gradingContainer}
                        <div className="col-lg-offset-1 col-lg-10 comment-section">
                            <div className={"grade-text-ctr"}>
                                {S.getLocaleText("assignmentView.gradeListing.user.commentsLabel")}
                            </div>
                            <SkilltronUI.util.ExpandingTextArea
                                ctrCls={"input-item"}
                                value={this.state.userComment}
                                focused={this.state.isCommentEdittable}
                                onChange={this.onCommentUpdate}
                                key={this.state.learnerQuestionIndex}
                                readonly={isUserGraded && !this.state.isCommentEdittable}
                                placeholder={S.getLocaleText("assignmentView.gradeListing.user.commentPlaceholder")}
                                maxCharacter={1000}
                                type="string"/>
                        </div>
                        <div className="col-lg-offset-1 col-lg-10 feedback-attachment-section">
                            {
                                isUserGraded && !this.state.isCommentEdittable
                                ? ""
                                : (
                                    <AppButton buttonIconCls="icon-attachment"
                                            buttonLabel={S.getLocaleText("assignmentView.addAttachment")}
                                            buttonCls="add-attachment-btn cta-button"
                                            clickHandler={this.showFileSelectionForNewAttachment}/>
                                )
                            }
                            {this.checkAndShowResponseFeedbackAttachments()}
                        </div>
                    </Scrollbars> 
                </div>
                {editCommentButton}
            </div>
        }

        var remainingStudentsOverlay = "";
        if (this.state.isCompactUserListingVisible) {
            var remainingUserList = this.props.userListing.map(function (user) {
                var userStatus = user.getUserStatus();
                if (userStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED ||
                    userStatus === Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED) {
                    return (
                        <SkilltronUI.util.UserListItem
                            userItem={user}
                            key={"useritem-{0}".format(user.userId)}
                            canSelectUser={true}
                            userSelectHandler={this.selectUserFromCompactUserListing}/>);
                }
            }, this);
            remainingStudentsOverlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="compact-user-listing responses-segregrated-view">
                    <div className="category-details-container category-details">
                        {remainingUserList}
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }


        var dropdownToggleCls = "grade-dropdown", gradingContainerLabel, gradeToggleContainerCls = "";
        if (this.props.assignmentData.canTrainerGradeThisAssignment(this.props.user.userId) || this.props.userToGrade.getUserManagerId()===this.props.user.userId) {
            if (!this.state.isGradingInputVisible) {
                dropdownToggleCls += " collapsed";
                if (this.state.userGrade) {
                    gradingContainerLabel = S.getLocaleText("assignmentView.gradeListing.user.userGradewithMaxPointsLabel")
                        .format(this.state.userGrade, this.props.assignmentData.getMaxPointsForQuestion(this.state.learnerQuestionIndex), this.state.learnerQuestionIndex + 1);
                } else {
                    gradingContainerLabel = S.getLocaleText("assignmentView.gradeListing.user.clickToGradeText")
                        .format(this.state.learnerQuestionIndex + 1);
                }
            } else {
                if (this.props.user.isK12Segment()) {
                    gradingContainerLabel = S.getLocaleText("assignmentView.gradeListing.user.teacherFeedbackLabel")
                        .format(this.state.learnerQuestionIndex + 1);
                }
                else {
                    gradingContainerLabel = S.getLocaleText("assignmentView.gradeListing.user.skillMasterFeedbackLabel")
                        .format(this.state.learnerQuestionIndex + 1);
                }
                learnerAssignmentCls += " fade-ui ";
            }
        } else {
            gradingContainerLabel = "Check the Analytics tab under the Assignment to know the assessment grades!"; // TODO:Ext
            gradeToggleContainerCls += " not-clickable";
        }

        var nextPreviousQuestionCls = "secondary-button " + (questionsLength === 1 ? "hide" : "");

        return (
            <div className={"assignment-grading-container-v2 {0}".format(ctrCls)}>
                <div className="assignment-student-details">
                    <div className="summary-text">
                        {S.getLocaleText("assignmentView.gradeListing.user.viewingLabel")}
                    </div>
                    <div className="student-name">{this.props.userToGrade.getUserFullName()}</div>
                    {
                        (this.props.isAnyOtherStudentAvailableForGrading) &&
                        <AppButton clickHandler={this.displayCompactUserListingOverlay}
                                   buttonIconCls="icon-dropdown"/>
                    }
                </div>
                <div
                    className={"assignment-grading assignment-analytics-v2 assignment-view-v2 {0}".format(learnerAssignmentCls)}>
                    <SkilltronUI.view.assignment.LearnerAssignmentActivityView
                        user={this.props.user}
                        isLearner={this.props.isLearner}
                        ref="learnerAssignment"
                        assignmentId={this.props.assignmentId}
                        activityTitle={this.props.activityTitle}
                        key={this.props.assignmentId}
                        isTeacherGrading={true}
                        onAttachmentSelection={this.onAttachmentSelection}
                        onAttachmentCancel={this.props.onAttachmentCancel}
                        onQuestionNavigate={this.updateGradingViewState}
                        userToGradeId={this.props.userToGrade.userId}
                        onAttachmentIndexUpdate={this.onLearnerAttachmentPreviewChange}
                        onRemoveFeedbackAttachment={this.onFeedbackAttachmentsRemove}
                        updateSeenQuestionsIndex={this.updateSeenQuestionsIndex}
                    />
                    <div className={"button-container grade-toggle-container " + gradeToggleContainerCls}
                         onClick={gradeToggleContainerCls === " not-clickable" ? Utils.emptyFn : this.toggleGradingView}>
                        <div className={"grade " + gradingToggleCls}>
                            {gradingContainerLabel}
                            <AppIcon iconCls="icon-dropdown" ctrCls={dropdownToggleCls}/>
                        </div>
                    </div>
                    {gradeSection}
                    <div className="button-container">
                        <AppButton buttonLabel="common.closeButton" clickHandler={this.props.onCancel}
                                   buttonIconCls="icon-close-delete" buttonCls="secondary-button"/>
                        <AppButton buttonLabel={S.getLocaleText("assignmentView.gradeListing.user.prevQuestionLabel")}
                                   clickHandler={this.moveTeacherToLearnersPreviousQuestion}
                                   disabled={(this.state.learnerQuestionIndex === 0)}
                                   buttonCls={nextPreviousQuestionCls}
                                   buttonIconCls="icon-previous"/>
                        <AppButton buttonLabel={S.getLocaleText("assignmentView.gradeListing.user.nextQuestionLabel")}
                                   clickHandler={this.moveTeacherToLearnersNextQuestion}
                                   disabled={(this.state.learnerQuestionIndex + 1 === questionsLength)}
                                   buttonCls={nextPreviousQuestionCls}
                                   buttonIconCls="icon-next"/>
                        {saveOrNextButton}
                        {retakeAssignmentButton}
                    </div>
                    {remainingStudentsOverlay}
                </div>
                {feedbackAttachmentView}
                {learnerAttachmentView}
            </div>
        );
    },

    /**
     * Update seen question array.
     * @param {Number} questionIndex Question index which has been viewed by evaluator
     */
    updateSeenQuestionsIndex(questionIndex) {
        const updatedSeenQuestionIndex = this.state.seenQuestionsIndex;
        updatedSeenQuestionIndex[questionIndex] = true;
        this.setState({
            seenQuestionsIndex : updatedSeenQuestionIndex
        });
    },

    checkAndShowResponseFeedbackAttachments: function () {
        var attachmentsDisplay = "";
        var attachments = this.state.feedbackAttachments;
        var isUserGraded = this.props.userToGrade.isUserGraded();
        if (attachments.length > 0) {
            var attachmentItems = [];
            attachments.forEach(function (attachment, index) {
                attachment.isDownloadable = true; // Response attachments are always downloadable
                attachmentItems.push(
                    <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                       onAttachmentSelection={this.openAttachment}
                                                                       isSelected={(this.state.selectedAttachmentNumber === index + 1)}
                                                                       attachmentData={attachment}
                                                                       user={this.props.user}
                                                                       notDeletable={isUserGraded && !this.state.isCommentEdittable}
                                                                       onRemoveAttachment={this.deleteFileAttachment}/>);
            }, this);

            attachmentsDisplay = (<div className="attachments-container">
                <ul className="file-attachments-list">
                    {attachmentItems}
                </ul>
            </div>);
        }

        return attachmentsDisplay;
    },

    openAttachment: function(attachment) {
        var index = this.state.feedbackAttachments.findIndex(function (a) {
            return a.attachmentId === attachment.attachmentId;
        });
        if(index > -1){
            this.setState({
                selectedAttachmentNumber: index + 1
            }, function(){
                if (this.refs.learnerAssignment) {
                    this.refs.learnerAssignment.closeAttachment && this.refs.learnerAssignment.closeAttachment(); 
                }
            })
        }
    },

    deleteFileAttachment: function (attachmentId, isNew, attachment) {
        if (this.refs.learnerAssignment) {
            this.refs.learnerAssignment.deleteFileAttachment(attachmentId, isNew, attachment);
        }
    },

    onFeedbackAttachmentsRemove: function(updatedFeedbackAttachments, removedItemIndex){
        var selectedAttachmentNumber = 0;
        if (removedItemIndex === this.state.selectedAttachmentNumber - 1) {
            selectedAttachmentNumber = 0;
        } else if (removedItemIndex < this.state.selectedAttachmentNumber - 1) {
            selectedAttachmentNumber = this.state.selectedAttachmentNumber - 1;
        } else {
            selectedAttachmentNumber = this.state.selectedAttachmentNumber;
        }
        this.setState({
            feedbackAttachments: updatedFeedbackAttachments,
            selectedAttachmentNumber: selectedAttachmentNumber
        })
    },

    renderAttachmentView: function () {
        if (this.state.selectedAttachmentNumber === 0) {
            return "";
        }
        var attachmentCollection;
        var currentQuestion = this.props.assignmentData.assignmentQuestions[this.state.learnerQuestionIndex];
        attachmentCollection = this.state.feedbackAttachments;
        var attachmentInfo = attachmentCollection[this.state.selectedAttachmentNumber - 1];
        var attachmentViewCls = "";
        if (Heuristix.support.isMobilePhone()) {
            attachmentViewCls = "col-xs-12";
        } else {
            attachmentViewCls = "col-xs-6";
        }
        return (
            <div
                className={"{0} assignment-attachment attachment-panel full-height position-relative ".format(attachmentViewCls)}>
                <SkilltronUI.view.attachment.AttachmentView key={attachmentInfo.attachmentId}
                                                            user={this.props.user}
                                                            learnerId={this.props.userToGrade.userId}
                                                            isPublished={false}
                                                            contextId={currentQuestion.questionId}
                                                            attachmentType={Skilltron.model.FileAttachment.AttachmentTypes.FILE}
                                                            contextType={Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK}
                                                            mediaType={Skilltron.model.FileAttachment.MediaTypes.FILE}
                                                            attachmentData={attachmentInfo}
                                                            onAttachmentEmbed={this.updateAttachmentData}
                                                            selectedAttachmentNumber={this.state.selectedAttachmentNumber}
                                                            onCancel={this.closeAttachment}/>
                <AppButton buttonCls="attachment-close-btn" buttonIconCls="icon-close-delete"
                           clickHandler={this.closeAttachment}/>
            </div>);
    },

    closeAttachment: function(){
        this.setState({
            selectedAttachmentNumber: 0
        })
    },

    updateAttachmentData: function (attachmentId, updatedAttachment) {
        var currAttachments = this.state.feedbackAttachments;
        if (currAttachments.length > 0) {
            var indexOfItemToReplace = currAttachments.findIndex(function (a) {
                return a.attachmentId === attachmentId;
            });
            if (indexOfItemToReplace === -1) {
                currAttachments.push(new Skilltron.model.FileAttachment(updatedAttachment));
            } else {
                currAttachments[indexOfItemToReplace] = new Skilltron.model.FileAttachment(updatedAttachment);
            }
            this.setState({});
        }
    },

    showFileSelectionForNewAttachment: function () {
        var currAttachments = this.state.feedbackAttachments;
        currAttachments.push(new Skilltron.model.FileAttachment({
            attachmentId: new Date().valueOf(),
            attachmentType: Skilltron.model.FileAttachment.AttachmentTypes.FILE,
            attachmentContextType: Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK,
            mediaType: Skilltron.model.FileAttachment.MediaTypes.FILE
        }));
        this.setState({
            selectedAttachmentNumber: currAttachments.length,
            feedbackAttachments: currAttachments
        }, this.props.onAttachmentSelection);
    },

    saveUserRubrics: function (questionRubrics,usersRubricGrades) {
        var userTotalScore = 0;
        questionRubrics.forEach(function (item) {
            var item = usersRubricGrades.find(function (grade) {
                return grade.rubricId === item.rubricId;
            });
            if (item.score) {
                userTotalScore = userTotalScore + (item.score * (item.weightage / 100))
            }
        }, this);
        userTotalScore = Number(Math.round(userTotalScore + 'e' + 2) + 'e-' + 2);
        this.setState({
            usersRubricGrades: usersRubricGrades,
            rubricsKey: new Date().valueOf()
        }, this.onRubricsGradingUpdated.bind(null, userTotalScore))


    },

    onAttachmentSelection: function () {
        this.setState({
            selectedAttachmentNumber: 0
        });
        this.props.onAttachmentSelection();
    },

    onLearnerAttachmentPreviewChange: function (state) {
        // Triggering a forced re-render
        this.setState({});
    },

    toggleGradingView: function () {
        this.setState({isGradingInputVisible: !this.state.isGradingInputVisible});
    },

    selectUserFromCompactUserListing: function (userObject) {
        this.displayCompactUserListingOverlay();
        this.props.onSelectionUser(userObject);
    },

    displayNextUser: function () {
        var currentUserIndex = this.props.selectedCategoryUserIdCollection.findIndex(function (participantUserId) {
            return this.props.userToGrade.userId === participantUserId;
        }, this);
        if (currentUserIndex === -1) {
            return "";
        }

        if (currentUserIndex + 1 === this.props.selectedCategoryUserIdCollection.length) {
            this.props.onCancel();
        }
        var nextUserId = this.props.selectedCategoryUserIdCollection[currentUserIndex + 1];
        var nextUser = this.props.userListing.find(function (userItem) {
            return nextUserId === userItem.userId;
        });

        this.props.onSelectionUser(nextUser);
    },

    findUnGradedUser: function () {
        var userToGrade;
        this.props.userListing.every(function (userItem) {
            if (userItem.didUserSubmitResponse()) {
                if (!userItem.isUserGraded()) {
                    userToGrade = userItem;
                    return false; // to break loop
                }
            }
            return true;
        });
        if (userToGrade) {
            this.props.onSelectionUser(userToGrade, true); // Passing true to refresh Review Submissions when going back to it
        } else {
            this.props.onCancel(true); // Passing true to refresh Review Submissions when going back to it
        }
    },

    displayCompactUserListingOverlay: function () {
        this.setState({isCompactUserListingVisible: !this.state.isCompactUserListingVisible});
    },

    enableEditModeForComment: function () {
        var questionId = this.props.assignmentData.getQuestionId(this.state.learnerQuestionIndex);
        this.setState({
            isCommentEdittable: true,
            userGrade: this.props.userToGrade.getUserGrade(questionId),
            userComment: this.props.userToGrade.getUserComment(questionId),
            usersRubricGrades: this.props.userToGrade.getUserGradedRubrics(questionId) || []
        });
    },

    onCommentUpdate: function (commentValue) {
        this.setState({userComment: commentValue});
    },

    onGradingUpdated: function (e) {
        var decimalRegex = /^[0-9]+[,.]+([0-9]+)?$/g;
        var isDecimalNumber = decimalRegex.test(e.currentTarget.value);
        if (!isDecimalNumber && isNaN(e.currentTarget.value)) {
            e.preventDefault();
            e.stopPropagation();
            return;
        }
        var gradeValue = parseFloat(e.currentTarget.value);
        var maxPoint = parseFloat(this.props.assignmentData.getMaxPointsForQuestion(this.state.learnerQuestionIndex));
        if (isNaN(gradeValue)) {
            gradeValue = 0;
            this.setState({userGrade: gradeValue});
        } else if (gradeValue <= maxPoint) {
            // we are directly setting the user-entered value to textbox, as it is within limits.
            this.setState({userGrade: e.currentTarget.value});
        }
    },

    onRubricsGradingUpdated: function (value) {
        var decimalRegex = /^[0-9]+[,.]+([0-9]+)?$/g;
        var isDecimalNumber = decimalRegex.test(value);
        if (!isDecimalNumber && isNaN(value)) {
            e.preventDefault();
            e.stopPropagation();
            return;
        }
        var gradeValue = parseFloat(value);
        var maxPoint = parseFloat(this.props.assignmentData.getMaxPointsForQuestion(this.state.learnerQuestionIndex));
        if (isNaN(gradeValue)) {
            gradeValue = 0;
            this.setState({userGrade: gradeValue});
        } else if (gradeValue <= maxPoint) {
            // we are directly setting the user-entered value to textbox, as it is within limits.
            this.setState({userGrade: value});
        }
    },

    validateGradeValue: function (e) {
        var gradeValue = parseFloat(e.currentTarget.value);
        if (isNaN(gradeValue)) {
            gradeValue = 0;
        }
        this.setState({userGrade: gradeValue});
    },


    getUpdatedGradeValueAndSave: function () {
        //saving data Locally
        var currentQuestionId = this.props.assignmentData.getQuestionId(this.state.learnerQuestionIndex);
        var updatedGradingObject = this.props.userToGrade.updateGradeForQuestion(currentQuestionId, {
            grade: this.state.userGrade,
            comment: this.state.userComment,
            usersRubricGrades: this.state.usersRubricGrades
        });
        this.props.userToGrade.setGradingInfo(updatedGradingObject, true);

        // create a collection of all grade info given by this trainer
        var gradesByCurrentUser = [], i = 0;
        for (i = 0; i < this.props.assignmentData.getTotalNumbersOfQuestion(); i++) {
            currentQuestionId = this.props.assignmentData.getQuestionId(i);
            gradesByCurrentUser.push({
                questionId: currentQuestionId,
                userGrade: this.props.userToGrade.getUserGrade(currentQuestionId),
                userComment: this.props.userToGrade.getUserComment(currentQuestionId),
                usersRubricGrades: this.props.userToGrade.getUserGradedRubrics(currentQuestionId)
            });
        }

        // Getting grade once from server and merging with client-side scores to avoid data over-writing due to concurrent grading from evaluators
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.gradeListing.user.saveLearnersGradeInProgress")});
        var getAssignmentDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getStudentAssignmentForGrading/{0}/{1}"
                .format(this.props.assignmentId, this.props.userToGrade.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var assignmentGradesOfUser = [];
                var data = JSON.parse(responseText);
                data.assignmentQuestions.forEach(function (assignmentQuestion) {
                    assignmentGradesOfUser.push({
                        questionId: assignmentQuestion.questionId,
                        gradeInfo: assignmentQuestion.gradeReceived
                    });
                });
                me.props.userToGrade.setGradingInfo(assignmentGradesOfUser); // Update all questions' gradinginfo value from server

                // Update each question's gradeinfo with the local trainer-given grade values in gradesByCurrentUser
                for (i = 0; i < me.props.assignmentData.getTotalNumbersOfQuestion(); i++) {
                    currentQuestionId = me.props.assignmentData.getQuestionId(i);
                    var questionGradeByCurrentUser = gradesByCurrentUser.find(function (g) {
                        return g.questionId === currentQuestionId;
                    });
                    if (questionGradeByCurrentUser) {
                        me.props.userToGrade.updateGradeForQuestion(currentQuestionId, {
                            grade: questionGradeByCurrentUser.userGrade,
                            comment: questionGradeByCurrentUser.userComment,
                            usersRubricGrades: questionGradeByCurrentUser.usersRubricGrades
                        });
                    }
                }

                var gradeCollection = {
                    userId: parseInt(me.props.userToGrade.userId),
                    assignmentId: me.props.assignmentId,
                    gradeValue: me.props.userToGrade.getGradingInfo(), // This object now has the latest merged gradinginfo
                    isTotalAchieved: me.props.assignmentData.isGradingAllowed() &&
                    me.props.assignmentData.getTotalMaxPoints() === me.props.userToGrade.getTotalUserGrade()
                };
                me.saveGradingOfLearner(gradeCollection);
            }
        });
        getAssignmentDetails.submitRequest();
    },

    saveGradingOfLearner: function (gradeInfoToSave) {
        var currentUserIndex = this.props.selectedCategoryUserIdCollection.findIndex(function (participantUserId) {
            return this.props.userToGrade.userId === participantUserId;
        }, this);
        if (currentUserIndex === -1) {
            Skilltron.app.AppHelper.hideLoadingMask();
            return "";
        }

        var nextUserId = this.props.selectedCategoryUserIdCollection[currentUserIndex + 1];
        var nextUser = this.props.userListing.find(function (userItem) {
            return nextUserId === userItem.userId;
        });

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/saveAssignmentGrade"),
            parameterString: JSON.stringify(gradeInfoToSave),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.userToGrade.setGradingComplete();
                if (currentUserIndex + 1 === me.props.selectedCategoryUserIdCollection.length) {
                    me.findUnGradedUser();
                } else {
                    if (!nextUser.isUserGraded()) {
                        me.props.onSelectionUser(nextUser, true); // Passing true to refresh Review Submissions when going back to it
                    } else {
                        me.props.onCancel(true); // Passing true to refresh Review Submissions when going back to it
                    }
                }
            }
        });
        saveOperation.submitRequest();
    },

    moveTeacherToLearnersNextQuestion: function () {
        var me = this;
        this.refs.learnerAssignment.moveUserToNextQuestion(null, null, function (feedbackAttachments) {
            me.updateGradingViewState(me.state.learnerQuestionIndex + 1, feedbackAttachments);
        });
    },

    updateGradingViewState: function (updatedLearnerQuestionIndex, feedbackAttachments) {
        if (this.props.assignmentData.canTrainerGradeThisAssignment(this.props.user.userId) || this.props.userToGrade.getUserManagerId()===this.props.user.userId) {
            var currentQuestionId = this.props.assignmentData.getQuestionId(this.state.learnerQuestionIndex);
            this.props.userToGrade.updateGradeForQuestion(currentQuestionId, {
                grade: this.state.userGrade,
                comment: this.state.userComment,
                usersRubricGrades: this.state.usersRubricGrades,
                selectedAttachmentNumber: 0
            });
        }

        var nextQuestionId = this.props.assignmentData.getQuestionId(updatedLearnerQuestionIndex);
        this.setState({
            learnerQuestionIndex: updatedLearnerQuestionIndex,
            userGrade: this.props.userToGrade.getUserGrade(nextQuestionId),
            userComment: this.props.userToGrade.getUserComment(nextQuestionId),
            rubricsKey: new Date().valueOf(),
            usersRubricGrades: this.props.userToGrade.getUserGradedRubrics(nextQuestionId) || [],
            selectedAttachmentNumber: 0,
            feedbackAttachments: feedbackAttachments || []
        });
    },

    moveTeacherToLearnersPreviousQuestion: function () {
        var me = this;
        this.refs.learnerAssignment.moveUserToPreviousQuestion(null, null, function (feedbackAttachments) {
            me.updateGradingViewState(me.state.learnerQuestionIndex - 1, feedbackAttachments);
        });
    },

    retakeAssignment: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        onSubmit={this.reOpenAssignment}
                        onCancel={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                        messageText={S.getLocaleText("notificationView.assignmentReOpenNotification").format(this.props.userToGrade.getUserFullName())}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    reOpenAssignment: function (e) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("assignmentView.gradeListing.user.reopeningAssignmentSubmissionLabel").format(this.props.userToGrade.getUserFullName())
        });
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/revertLearnerStatus?assignmentId={0}&learnerUserId={1}"
                .format(this.props.assignmentId, this.props.userToGrade.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.userToGrade.removeLearnerGrade();
                me.props.onLearnerRetakeAssignment(me.props.userToGrade.userId);
            }
        });
        saveOperation.submitRequest();
        Skilltron.app.AppHelper.hideUserAlert();
    },

});
