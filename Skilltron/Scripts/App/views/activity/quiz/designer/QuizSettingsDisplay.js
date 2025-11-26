Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizSettingsDisplay = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        quizId: React.PropTypes.number.isRequired,
        quizSettings: React.PropTypes.object.isRequired,
        isMandatory: React.PropTypes.bool,
        isRevealed: React.PropTypes.bool,
        editable: React.PropTypes.bool,
        onDone: React.PropTypes.func,
        onSave: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onRevealedStatusChange: React.PropTypes.func,
        toAllowSettingsChange: React.PropTypes.bool,
        questions: React.PropTypes.array,
        saveOnOpen: React.PropTypes.bool,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            editable: false,
            isMandatory: false,
            isRevealed: false,
            toAllowSettingsChange: true,
            onDone: Utils.emptyFn,
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onRevealedStatusChange: Utils.emptyFn,
            calculatedSubsetOfQuestions: false,
            saveOnOpen: false,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            quizSettings: new Skilltron.model.quiz.QuizSettings(JSON.parse(JSON.stringify(this.props.quizSettings))),
            quizSettingsMirror: this.createQuizSettingsMirror(new Skilltron.model.quiz.QuizSettings(JSON.parse(JSON.stringify(this.props.quizSettings)))),
            isMandatory: this.props.isMandatory,
            isRevealed: this.props.isRevealed,
            isSaved: false,
            filterCriteriaCollection: [],
            previewQuestionPopupVisible: false,
            previewedQuestion: false
            // questionRandomisedBasedOn: Skilltron.model.quiz.QuizSettings.RandomisedState.SECTION_DIFFICULTY_BOTH // 1 - section & difficulty, 2 - difficulty level
        };
    },

    componentDidMount: function () {
        if (!this.props.toAllowSettingsChange && this.state.quizSettings.canEditPassCriteria) {
            this.refs.passCriteria.focus();
        }
        if (this.props.saveOnOpen) {
            this.saveQuizSettings();
        }
    },

    render: function () {
        var markingSchemeItems = [
            <li className="marking-scheme-heading" key={0}>
                <div className="difficulty-level-name"/>
                <div
                    className="positive points-value-section text-center">{S.getLocaleText("quizView.quizSettings.correctAnswerPoints")}</div>
                <div
                    className="negative points-value-section text-center">{S.getLocaleText("quizView.quizSettings.wrongAnswerPoints")}</div>
            </li>
        ];
        var optionalAttributes = {};
        if (!this.props.editable) {
            optionalAttributes.disabled = "disabled";
        }
        this.state.quizSettings.getMarkingScheme().forEach(function (markingSchemeItem, i) {
            markingSchemeItems.push(
                <li className="marking-scheme-item" key={i + 1}>
                    <div className="difficulty-level-name">{markingSchemeItem.difficultyLevelName}</div>
                    <div className={"points-value-section"}>
                        <input type="text" className="positive points-value text-center text-uppercase"
                               value={markingSchemeItem.positivePoints} {...optionalAttributes}
                               onChange={this.updatePositivePoints}
                               onBlur={this.validatePositiveNumericInput}
                               data-difficultylevelid={markingSchemeItem.difficultyLevelId}
                               disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                        />
                    </div>
                    <div className={"points-value-section"}>
                        <input type="text" className="negative points-value text-center text-uppercase"
                               value={markingSchemeItem.negativePoints} {...optionalAttributes}
                               onChange={this.updateNegativePoints}
                               onBlur={this.validateNegativeNumericInput}
                               data-difficultylevelid={markingSchemeItem.difficultyLevelId}
                               disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                        />
                    </div>
                </li>);
        }, this);

        var allowedDurationValue = this.state.quizSettings.getAllowedDuration(),
            isDurationSpecified = allowedDurationValue !== -1;

        var allowOnlyForwardNavigation = this.state.quizSettings.allowOnlyForwardNavigation;
        var mainButton;
        if (!this.state.isSaved || this.isSaveNeeded()) {
            mainButton =
                <AppButton disabled={!this.isSaveOperationAllowed()} buttonLabel="common.saveButton" buttonCls="action"
                           buttonIconCls="icon-save"
                           clickHandler={this.saveQuizSettings}/>
        }

        var ctrCls = this.props.ctrCls + " data-input-form quiz-settings-ctr " +
            "col-xs-12 ";

        var enableReattemptSetting = (this.state.quizSettings.passCriteria && this.props.editable && this.props.toAllowSettingsChange);

        var passCriteriaEditLater = "";
        if (this.props.editable && this.props.toAllowSettingsChange) {
            passCriteriaEditLater = <SkilltronUI.util.Checkbox
                disabled={!this.props.editable || (this.props.editable && (this.state.quizSettings.passCriteria === "" || this.state.quizSettings.passCriteria === 0))}
                cls="enabled-status"
                checkBoxLabel={S.getLocaleText("quizView.quizSettings.editLater")}
                checked={this.state.quizSettings.canEditPassCriteria}
                onCheckboxChange={this.setPassCriteriaEditStatus}/>;
        }

        var passCriteriaEditMessage = "";
        if (!this.props.toAllowSettingsChange && this.state.quizSettings.canEditPassCriteria) {
            passCriteriaEditMessage = <div className={"pass-criteria-edit-msg"}>
                <span className={"required-symbol"}>{"*"}</span>
                {S.getLocaleText("quizView.quizSettings.editWarning")}
            </div>
        }

        return (
            <div className={"quiz-config-ctr"}>
                <Scrollbars className={"quiz-settings-scroll-bar "}>
                    <div className={ctrCls}>
                        {this.props.user.isProctoringEnabled() && this.displayAiProctoringSetting()}
                        {this.displayQuizRandomisationSettings()}
                        <div
                            className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.questionsForLearnersMsg")}</div>
                        {this.displayHowLearnerSeeQuestions()}
                        <div
                            className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.markScheme")}</div>
                        <ul className="marking-scheme-section">
                            {markingSchemeItems}
                        </ul>
                        <ul className="quiz-settings-section">
                            <li className="list-item not-clickable settings-section-item">
                                <div className="section-text">
                                    <span>{S.getLocaleText("quizView.quizSettings.passCriteria")}</span>
                                    <input
                                        disabled={(!this.props.editable || !this.props.toAllowSettingsChange) && !this.state.quizSettings.canEditPassCriteria}
                                        type="text"
                                        ref={"passCriteria"}
                                        className="text-center allowed-duration-input"
                                        value={this.state.quizSettings.passCriteria}
                                        onChange={this.updatePassingCriteriaValue}/>
                                    <span>{S.getLocaleText("quizView.quizSettings.totalMarks")}</span>
                                </div>
                                {passCriteriaEditLater}
                                {passCriteriaEditMessage}
                            </li>
                            <li className="list-item not-clickable settings-section-item reattempt-type-ctr">
                                <div className="section-text">
                                    <span>{S.getLocaleText("quizView.quizSettings.allowFor")}</span>
                                    <input disabled={!enableReattemptSetting} type="text"
                                           className="text-center allowed-duration-input"
                                           value={this.state.quizSettings.reattemptsAllowed}
                                           onChange={this.updateReattemptValue}/>
                                    <span>{S.getLocaleText("quizView.quizSettings.reattemptCountMessage")}</span>
                                    <SkilltronUI.util.Checkbox disabled={this.isBeatScoreCheckboxDisabled()}
                                                               cls="enabled-status reattemptType-check"
                                                               checked={this.state.quizSettings.isReattemptToBeatScore}
                                                               checkBoxLabel={S.getLocaleText("quizView.quizSettings.reattemptForPass")}
                                                               onCheckboxChange={this.setReattemptType}/>
                                </div>
                            </li>

                        </ul>

                        {/* Quiz Timing Section */}
                        <div
                            className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.quizTiming.heading")}</div>
                        <ul className="quiz-settings-section">
                            <li className="list-item not-clickable settings-section-item">
                                <SkilltronUI.util.Checkbox
                                    disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                    cls="enabled-status"
                                    checked={!isDurationSpecified}
                                    onCheckboxChange={this.setQuizTimeDirectly} data={"-1"}/>
                                <div className="section-text">
                                    {S.getLocaleText("quizView.quizSettings.quizTiming.quizNoTime")}
                                </div>
                            </li>
                            <li className="list-item not-clickable settings-section-item">
                                <SkilltronUI.util.Checkbox
                                    disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                    cls="enabled-status"
                                    checked={isDurationSpecified}
                                    onCheckboxChange={this.setQuizTimeDirectly} data={"0"}/>
                                <div className="section-text">
                                    <span>{S.getLocaleText("quizView.quizSettings.quizTiming.overallTimeLabel")}</span>
                                    <SkilltronUI.util.ActionInput
                                        allowOnlyNumbers={true}
                                        parseValue={true}
                                        inputType='number'
                                        ctrCls="text-center allowed-duration-input without-spinner"
                                        onChange={this.updateAllowedDuration}
                                        readonly={!this.props.editable || !isDurationSpecified}
                                        value={allowedDurationValue === -1 ? 0 : allowedDurationValue}
                                    />
                                    <span>{S.getLocaleText("common.minutes")}</span>
                                </div>
                            </li>
                            <li className="list-item not-clickable settings-section-item sub-section">
                                <SkilltronUI.util.Checkbox
                                    disabled={!this.props.editable || !this.props.toAllowSettingsChange || !isDurationSpecified}
                                    cls="enabled-status"
                                    checked={allowOnlyForwardNavigation}
                                    onCheckboxChange={this.setForwardNavigationOnly}/>
                                <div className="section-text">
                                    {S.getLocaleText("quizView.quizSettings.forwardNavigation")}
                                </div>
                            </li>
                        </ul>

                        {/* Other Settings Section */}
                        <div
                            className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.otherSettings.heading")}</div>
                        {this.renderOtherSettings()}
                        {this.displayQuestionPreviewPopup()}
                    </div>
                </Scrollbars>
                <div className="button-container text-center">
                    <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                               clickHandler={this.props.onCancel}/>
                    {mainButton}
                </div>
            </div>
        );
    },

    renderOtherSettings: function () {
        return (
            <ul className="quiz-settings-section">
                {this.renderHideResultSettings()}
                {this.renderRevealAnswersOnSubmissionSettings()}
                {this.renderRevealShowAnswersByQuestionSettings()}
                {this.renderRevealExplanationAfterAttendingQuestionSettings()}
                {this.renderRevealQuizBenchMarkSettings()}
                {this.renderMandatorySettings()}
                {this.renderCompletionMandatorySettings()}
                {this.renderSubmitWithoutAnsweringSettings()}
                {this.renderRevealCorrectnessOfSelectedOptionSettings()}
            </ul>
        )
    },

    renderHideResultSettings: function () {
        const isDisable = !this.props.editable || !this.props.toAllowSettingsChange || this.state.quizSettings.reattemptsAllowed != 0
        const disableCls = isDisable ? "disabled" : ""
        return (
            <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox
                    disabled={isDisable}
                    cls="enabled-status"
                    checked={this.state.quizSettings.canHideResults}
                    onCheckboxChange={this.setHideResults}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.hideResults")}
                </div>
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText("quizView.quizSettings.hideResultsTooltip")}
                    position={"top"}>
                    <AppIcon iconCls="icon-info"/>
                </SkilltronUI.util.Tooltip>
            </li>
        )
    },

    renderRevealAnswersOnSubmissionSettings: function () {
        const isDisable = !this.props.editable || this.state.quizSettings.isRevealCorrectnessOfOption || !this.props.toAllowSettingsChange;
        const disableCls = isDisable ? "disabled" : ""
        return (
            <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox disabled={isDisable}
                                           cls="enabled-status"
                                           checked={this.state.isRevealed}
                                           onCheckboxChange={this.setRevealedStatus}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.revealAnswersOnSubmit")}
                </div>
            </li>
        )
    },

    renderRevealShowAnswersByQuestionSettings: function () {
        const allowedDurationValue = this.state.quizSettings.getAllowedDuration();
        const isDurationSpecified = allowedDurationValue !== -1;
        const isDisabled = this.isInstantRevealDisabled();
        const disableCls = isDisabled ? "disabled" : ""
        if (!isDurationSpecified) {
            return <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox disabled={isDisabled}
                                           cls="enabled-status"
                                           checked={this.state.quizSettings.shouldRevealExplanationByQuestion}
                                           onCheckboxChange={this.setRevealExplanationByQuestion}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.revealAnswerByQuestion")}
                </div>
            </li>
        }
    },

    renderRevealExplanationAfterAttendingQuestionSettings: function () {
        if (this.state.isRevealed || this.state.quizSettings.shouldRevealExplanationByQuestion) {
            const isDisable = !this.props.editable || !this.props.toAllowSettingsChange;
            const disableCls = isDisable ? "disabled" : ""
            return <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox disabled={isDisable} cls="enabled-status"
                                           checked={this.state.quizSettings.shouldRevelExplanation}
                                           onCheckboxChange={this.setRevealExplanationStatus}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.revealExplanation")}
                </div>
            </li>
        }
    },

    renderRevealQuizBenchMarkSettings: function () {
        if (this.props.user.isK12Segment()) {
            const isDisable = !this.props.editable
            const disableCls = isDisable ? "disabled" : ""
            return <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox disabled={isDisable} cls="enabled-status"
                                           checked={this.state.quizSettings.isRevealedBenchmarkReport}
                                           onCheckboxChange={this.setRevealedBenchmarkStatus}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.revealBenchmarksOnSubmission")}
                </div>
            </li>
        }
    },

    renderMandatorySettings: function () {
        const isDisable = !this.props.editable || !this.props.toAllowSettingsChange;
        const disableCls = isDisable ? "disabled" : ""
        return <li className={`list-item not-clickable settings-section-item mandatory-manipulator ${disableCls}`}>
            <SkilltronUI.util.Checkbox
                disabled={isDisable}
                cls="enabled-status"
                checked={this.state.isMandatory}
                onCheckboxChange={this.setMandatoryStatus}/>
            <div className="section-text">
                {S.getLocaleText("quizView.quizSettings.mandatoryQuiz")}
            </div>
        </li>
    },

    renderCompletionMandatorySettings: function () {
        const enableReattemptSetting = (this.state.quizSettings.passCriteria && this.props.editable && this.props.toAllowSettingsChange);
        if (!this.props.user.isK12Segment()) {
            const isDisable = !this.props.editable || !this.state.isMandatory || !enableReattemptSetting || !this.props.toAllowSettingsChange || this.state.quizSettings.canEditPassCriteria
            const disableCls = isDisable ? "disabled" : ""
            return <li
                className={`list-item not-clickable settings-section-item mandatory-manipulator pass-completion ${disableCls}`}>
                <SkilltronUI.util.Checkbox
                    disabled={isDisable}
                    cls="enabled-status"
                    checked={this.state.quizSettings.isPassNeeded}
                    onCheckboxChange={this.setCompletionSettings}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.completionSettings")}
                </div>
            </li>
        }
    },

    renderSubmitWithoutAnsweringSettings: function () {
        const isDisable = !this.props.editable || this.state.quizSettings.shouldRevealExplanationByQuestion || !this.props.toAllowSettingsChange || this.state.quizSettings.isRevealCorrectnessOfOption;
        const disableCls = isDisable ? "disabled" : ""
        return (
            <li className={`list-item not-clickable settings-section-item ${disableCls}`}>
                <SkilltronUI.util.Checkbox
                    disabled={isDisable}
                    cls="enabled-status"
                    checked={this.state.quizSettings.allowPartialSubmission}
                    onCheckboxChange={this.setPartialSubmissionStatus}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.allowPartialSubmission")}
                </div>
            </li>
        )
    },

    renderRevealCorrectnessOfSelectedOptionSettings: function () {
        const isEnable = this.canEnableRevealCorrectnessOfSelectionOptionSettings();
        const disableCls = isEnable ? "" : "disabled"
        return (
            <li className={`list-item not-clickable settings-section-item ${disableCls} correctness-option`}>
                <SkilltronUI.util.Checkbox
                    disabled={!isEnable}
                    cls="enabled-status"
                    checked={!!this.state.quizSettings?.isRevealCorrectnessOfOption}
                    onCheckboxChange={this.onChangeRevealCorrectnessOption}/>
                <div className="section-text">
                    {S.getLocaleText("quizView.quizSettings.revealCorrectnessOfOption")}
                </div>
            </li>
        )
    },

    canEnableRevealCorrectnessOfSelectionOptionSettings: function () {
        const {
            reattemptsAllowed,
            shouldRevelExplanation,
            shouldRevealExplanationByQuestion,
            allowPartialSubmission
        } = this.state.quizSettings;
        /** This option can enabled only for un-timed quiz **/
        const allowedDurationValue = this.state.quizSettings.getAllowedDuration();
        const isDurationSpecified = allowedDurationValue !== -1;

        /** This option can be only selected if the number of reattempts are more than 0 or -1 **/
        const isReattemptEnabled = reattemptsAllowed > 0 || reattemptsAllowed == -1;
        /**
         * If "Reveal correctness of selected option" has been enabled then the following settings need to be disabled and vice versa
         *
         * 1. Reveal answers to participants on submission
         * 2. Reveal answers to participants after attending a question (Only for untimed Quiz)
         * 3. Reveal Explanation post Quiz
         */
        /**
         * If 'Reveal correctness of selected option' is enabled then 'Allow participants to submit without answering all questions' option will be disabled and vice versa.
         */
        const isRevealAnswerOrExplanationEnabled = this.state.isRevealed || shouldRevelExplanation || shouldRevealExplanationByQuestion;
        return this.props.editable && this.props.toAllowSettingsChange && isReattemptEnabled && !isRevealAnswerOrExplanationEnabled && !isDurationSpecified && !allowPartialSubmission;
    },

    isInstantRevealDisabled: function () {
        if (this.props.editable) {
            if (this.state.quizSettings.reattemptsAllowed > 0 || this.state.quizSettings.reattemptsAllowed === -1 || !this.props.toAllowSettingsChange) {
                return true;
            } else {
                return false;
            }
        } else {
            return true
        }
    },

    isBeatScoreCheckboxDisabled: function () {
        if (this.props.editable && this.props.toAllowSettingsChange) {
            if (this.state.quizSettings.reattemptsAllowed > 0 || this.state.quizSettings.reattemptsAllowed === -1) {
                return false;
            } else {
                return true;
            }
        } else {
            return true
        }
    },

    isSaveOperationAllowed: function () {
        if (this.props.editable) {
            const allowedDuration = this.state.quizSettings.getAllowedDuration();
            if (allowedDuration !== -1 && !allowedDuration) {
                return false;
            }
            if (this.state.quizSettings.selectAllQuestions) {
                return true;
            } else {
                //check if there is any non zero breakdown available
                var breakdownCriteria = this.state.quizSettings.questionBreakdown;
                var isNonZeroPresent = false;
                if (this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()) {
                    breakdownCriteria.forEach(function (criteriaItem) {
                        criteriaItem.valueCollection.forEach(function (difficultyLevelItem) {
                            if (!isNonZeroPresent) {
                                isNonZeroPresent = (difficultyLevelItem.value > 0)
                            }
                        });
                    });
                } else {
                    breakdownCriteria.forEach(function (criteriaItem) {
                        if (!isNonZeroPresent) {
                            isNonZeroPresent = (criteriaItem.value > 0);
                        }
                    });
                }
                return isNonZeroPresent;
            }
        } else {
            return false;
        }
    },

    displayQuestionPreviewPopup: function () {
        var toReturn = "";
        if (this.state.previewQuestionPopupVisible) {
            var popupHeading = "";
            if (!this.state.quizSettings.shouldJumbleQuestion) {
                popupHeading = S.getLocaleText("quizView.quizSettings.questionSameOrder");
            } else {
                popupHeading = S.getLocaleText("quizView.quizSettings.questionsDifferentOrder")
            }

            var questionCollection = this.state.quizSettings.selectedQuestionCollection.map(function (questionNo) {

                var questionItem = this.props.questions.find(function (questionItem) {
                    return (questionItem.questionNo === questionNo);
                });
                var selectedDifficultyItem = this.state.quizSettings.markingScheme.find(function (difficultyLevelItem) {
                    return (difficultyLevelItem.difficultyLevelId === questionItem.difficultyLevel);
                });
                return (
                    <li key={questionNo} className="question-item">
                        <div className="col-xs-6">
                            {questionItem.questionObject.question.itemText}
                        </div>
                        <div className="col-xs-3">
                            {questionItem.sectionName}
                        </div>
                        <div className="col-xs-3">
                            {selectedDifficultyItem.difficultyLevelName}
                        </div>
                    </li>
                );
            }, this);


            toReturn = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="preview-question-overlay">
                    <div className="container">
                        <div className="heading-text">
                            {popupHeading}
                        </div>
                        <ul className="question-listing-wrapper">
                            <li key={-1} className="question-item header-row">
                                <div className="col-xs-6">
                                    {S.getLocaleText("quizView.quizSettings.questionText")}
                                </div>
                                <div className="col-xs-3">
                                    {S.getLocaleText("quizView.quizSettings.sectionName")}
                                </div>
                                <div className="col-xs-3">
                                    {S.getLocaleText("quizView.quizSettings.difficultyLevel")}
                                </div>
                            </li>
                        </ul>
                        <ul className="question-listing-wrapper">
                            {questionCollection}
                        </ul>
                        <div className="button-container">
                            <AppButton buttonLabel="common.cancelButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonIconCls="icon-wrong"
                                       clickHandler={this.removeQuestionToPreview}
                            />
                            <AppButton buttonLabel="common.proceed"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-correct"
                                       clickHandler={this.proceedWithPreviewedQuestion}
                            />
                        </div>
                        <AppButton buttonCls="close-popup secondary-button"
                                   clickHandler={this.removeQuestionToPreview}
                                   buttonIconCls="icon-close-delete"/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return toReturn;
    },

    proceedWithPreviewedQuestion: function () {
        this.setState({
            previewQuestionPopupVisible: false
        }, function () {
            this.saveQuizSettings();
        });
    },

    renderQuestionToPreview: function () {
        this.state.quizSettings.setQuestionCount(this.state.quizSettings.selectedQuestionCollection.length);
        this.setState({
            previewQuestionPopupVisible: true,
            previewedQuestion: true
        });
    },

    removeQuestionToPreview: function () {
        this.setState({
            previewQuestionPopupVisible: false
        });
    },

    updatePassingCriteriaValue: function (e) {
        var newPassCriteriaValue = e.currentTarget.value ? parseInt(e.currentTarget.value) : 0;
        if (newPassCriteriaValue <= 100) {
            var settings = this.state.quizSettings;
            if (newPassCriteriaValue === 0 && this.props.toAllowSettingsChange) {
                settings.setReattemptValue(0);
                settings.isReattemptToBeatScore = false;
                settings.isPassNeeded = false;
                settings.canEditPassCriteria = false;
            }
            settings.setPassCriteriaValue(newPassCriteriaValue);
            if (!this.props.toAllowSettingsChange && this.state.quizSettings.canEditPassCriteria && newPassCriteriaValue === 0) {
                settings.setPassCriteriaValue(1);
            }

            this.setState({
                quizSettings: settings
            });
        }
    },

    updateReattemptValue: function (e) {
        var value;
        if (e.currentTarget.value) {
            if (e.currentTarget.value === "0-") {
                value = -1;
            } else {
                if (parseInt(e.currentTarget.value) >= -1) {
                    value = parseInt(e.currentTarget.value)
                } else {
                    value = 0
                }
            }
        } else {
            value = 0
        }

        var settings = this.state.quizSettings;
        if (value > 0 || value === -1) {
            settings.shouldRevealExplanationByQuestion = false;
            settings.canHideResults = false;
        } else if (value === 0) {
            settings.isReattemptToBeatScore = false;
            settings.isRevealCorrectnessOfOption = false;
        }
        if (value <= 100) {
            settings.setReattemptValue(value);
            this.setState({
                quizSettings: settings
            });
        }
    },

    jumbleQuestionForParticipant: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.shouldJumbleQuestion = !this.state.quizSettings.shouldJumbleQuestion;
        quizSettings.differentQuestionForLearners = false;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setQuestionSetValue: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.differentQuestionForLearners = !this.state.quizSettings.differentQuestionForLearners;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setQuizproctoredValue: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.isProctoredQuiz = !this.state.quizSettings.isProctoredQuiz;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setRevealExplanationStatus: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.shouldRevelExplanation = !this.state.quizSettings.shouldRevelExplanation;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setRevealExplanationByQuestion: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.shouldRevealExplanationByQuestion = !quizSettings.shouldRevealExplanationByQuestion;
        if (quizSettings.shouldRevealExplanationByQuestion) {
            quizSettings.allowPartialSubmission = false;
        } else if (!this.state.isRevealed) {
            quizSettings.shouldRevelExplanation = false;
        }
        this.setState({
            quizSettings: quizSettings
        });
    },

    setRevealedStatus: function () {
        var quizSettings = this.state.quizSettings;
        if (this.state.isRevealed && !this.state.quizSettings.shouldRevealExplanationByQuestion) {
            quizSettings.shouldRevelExplanation = false;
        }
        this.setState({
            isRevealed: !this.state.isRevealed,
            quizSettings: quizSettings
        }, function () {
            this.props.onRevealedStatusChange(this.state.isRevealed);
        });
    },

    setHideResults: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.canHideResults = !this.state.quizSettings.canHideResults
        this.setState({
            quizSettings: quizSettings
        });
    },

    setRevealedBenchmarkStatus: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.isRevealedBenchmarkReport = !this.state.quizSettings.isRevealedBenchmarkReport;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setPartialSubmissionStatus: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.allowPartialSubmission = !this.state.quizSettings.allowPartialSubmission;
        if (quizSettings.allowPartialSubmission) {
            quizSettings.isRevealCorrectnessOfOption = false;
        }
        this.setState({
            quizSettings: quizSettings
        });
    },

    onChangeRevealCorrectnessOption: function () {
        const quizSettings = this.state.quizSettings;
        quizSettings.isRevealCorrectnessOfOption = !this.state.quizSettings?.isRevealCorrectnessOfOption;
        quizSettings.allowPartialSubmission = quizSettings.isRevealCorrectnessOfOption ? false : this.state.quizSettings?.allowPartialSubmission;
        this.setState({
            quizSettings: quizSettings
        })
    },

    setMandatoryStatus: function () {
        var updatedState = !this.state.isMandatory;
        this.setState({
            isMandatory: updatedState
        }, function () {
            if (!updatedState) {
                var quizSettings = this.state.quizSettings;
                quizSettings.isPassNeeded = false;
                this.setState({
                    quizSettings: quizSettings
                });
            }
        });
    },

    setCompletionSettings: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.isPassNeeded = !quizSettings.isPassNeeded;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setPassCriteriaEditStatus: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.canEditPassCriteria = !quizSettings.canEditPassCriteria;
        this.setState({
            quizSettings: quizSettings
        }, function () {
            if (quizSettings.canEditPassCriteria) {
                quizSettings.isPassNeeded = false;
                this.setState({
                    quizSettings: quizSettings
                });
            }
        });
    },

    setReattemptType: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.isReattemptToBeatScore = !quizSettings.isReattemptToBeatScore;
        this.setState({
            quizSettings: quizSettings
        });
    },

    updatePositivePoints: function (e) {
        var difficultyLevelId = parseInt(e.currentTarget.getAttribute("data-difficultylevelid"));
        var points = e.currentTarget.value/* ? parseFloat(e.currentTarget.value) : 0*/;
        /*if (points < 0) {
            return;
        }*/

        var settings = this.state.quizSettings,
            PointTypes = Skilltron.model.quiz.QuizQuestionDifficultyLevel.PointTypes;
        settings.setMarkingSchemePoints(difficultyLevelId, PointTypes.POSITIVE, points);
        this.setState({
            quizSettings: settings
        });
    },

    updateNegativePoints: function (e) {
        var difficultyLevelId = parseInt(e.currentTarget.getAttribute("data-difficultylevelid"));
        var points = e.currentTarget.value/* ? parseFloat(e.currentTarget.value) : 0*/;
        /*if (points < 0) {
            return;
        }*/

        var settings = this.state.quizSettings,
            PointTypes = Skilltron.model.quiz.QuizQuestionDifficultyLevel.PointTypes;
        settings.setMarkingSchemePoints(difficultyLevelId, PointTypes.NEGATIVE, points);
        this.setState({
            quizSettings: settings
        });
    },

    validatePositiveNumericInput: function (e) {
        var difficultyLevelId = parseInt(e.currentTarget.getAttribute("data-difficultylevelid"));
        var points = e.currentTarget.value ? parseFloat(e.currentTarget.value) : 0;
        if (isNaN(points)) {
            points = 0;
        }
        var settings = this.state.quizSettings,
            PointTypes = Skilltron.model.quiz.QuizQuestionDifficultyLevel.PointTypes;
        settings.setMarkingSchemePoints(difficultyLevelId, PointTypes.POSITIVE, points);
        this.setState({
            quizSettings: settings
        });
    },

    validateNegativeNumericInput: function (e) {
        var difficultyLevelId = parseInt(e.currentTarget.getAttribute("data-difficultylevelid"));
        var points = e.currentTarget.value ? parseFloat(e.currentTarget.value) : 0;
        points = parseFloat(points);
        if (isNaN(points)) {
            points = 0;
        }
        if (points > 0) {
            points = points * -1;
        }
        var settings = this.state.quizSettings,
            PointTypes = Skilltron.model.quiz.QuizQuestionDifficultyLevel.PointTypes;
        settings.setMarkingSchemePoints(difficultyLevelId, PointTypes.NEGATIVE, points);
        this.setState({
            quizSettings: settings
        });
    },

    updateAllowedDuration: function (value) {
        if (value < 0 || isNaN(value)) return;
        var settings = this.state.quizSettings;
        settings.setAllowedDuration(value);
        this.setState({
            quizSettings: settings
        });
    },

    setForwardNavigationOnly: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.allowOnlyForwardNavigation = !quizSettings.allowOnlyForwardNavigation;
        this.setState({
            quizSettings: quizSettings
        });
    },

    setQuizTimeDirectly: function (checked, e, allowedDuration) {
        var settings = this.state.quizSettings;
        settings.setAllowedDuration(parseInt(allowedDuration));
        if (settings.allowedDuration !== -1) {
            settings.shouldRevealExplanationByQuestion = false;
            settings.isRevealCorrectnessOfOption = false;
        } else {
            settings.allowOnlyForwardNavigation = false;
        }

        if (!this.state.isRevealed && !settings.shouldRevealExplanationByQuestion) {
            settings.shouldRevelExplanation = false;
        }
        this.setState({
            quizSettings: settings
        });
    },

    saveQuizSettings: function () {
        if (!this.state.quizSettings.selectAllQuestions && !this.state.quizSettings.differentQuestionForLearners && !this.state.previewedQuestion && this.state.quizSettings.selectedQuestionCollection.length === 0) {
            this.calculatedSubsetOfQuestions();
        } else if (this.state.quizSettings.differentQuestionForLearners) {
            var selectedQuestionIds = this.state.quizSettings.getSelectedQuestionIds(this.props.questions);
            this.state.quizSettings.setQuestionCount(selectedQuestionIds.length);
        } else if (this.state.quizSettings.selectAllQuestions) {
            this.state.quizSettings.setQuestionCount(this.props.questions.length);
        }
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.quizSettings.saveInProgress")});
        var dataToSave = {
            quizId: this.props.quizId,
            quizMetaData: JSON.stringify(this.state.quizSettings),
            isRevealed: this.state.isRevealed,
            isMandatory: this.state.isMandatory
        };

        var me = this;
        var saveUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/saveQuizSettings"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    isSaved: true,
                    quizSettingsMirror: me.createQuizSettingsMirror(me.state.quizSettings),
                }, function () {
                    me.props.onSave(me.state.quizSettings.clone(), me.state.isMandatory, me.state.isRevealed);
                });
            }
        });
        saveUserOperation.submitRequest({
            errorHandler: function(errorCode,errorText,responseText){
                var response = JSON.parse(responseText);
                if(response.errorCode == "NON_MANDATORY_UPDATE_NOT_ALLOWED"){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var {showMandatoryActivityPopup} = me.props;
                    me.setState({
                        quizSettings: new Skilltron.model.quiz.QuizSettings(JSON.parse(JSON.stringify(me.state.quizSettingsMirror))),
                        isRevealed: me.props.isRevealed,
                        isMandatory: me.props.isMandatory
                    })
                    me.props.onCancel();
                    showMandatoryActivityPopup();
                }
            }
        });
    },

    triggerDone: function () {
        this.props.onDone(this.state.quizSettings);
    },

    setQuestionSelectionStatus: function () {
        var quizSettings = this.state.quizSettings;
        quizSettings.selectAllQuestions = !this.state.quizSettings.selectAllQuestions;
        this.setState({quizSettings: quizSettings});
    },

    displayHowLearnerSeeQuestions: function () {
        var differentQuestionsForLearnerOption = "";
        if (!this.state.quizSettings.shouldDisplayAllQuestionsToLearner()) {
            var differentQuestionsForLearnerOption = (
                <li className="list-item not-clickable settings-section-item">
                    <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                               cls="enabled-status"
                                               checked={this.state.quizSettings.differentQuestionForLearners}
                                               onCheckboxChange={this.setQuestionSetValue} data={"-1"}/>
                    <div className="section-text">
                        {S.getLocaleText("quizView.quizSettings.differentQuestionsBasedOnSettings")}
                    </div>
                </li>
            );
        }
        var previewQuestionButton = "";
        if (this.props.editable && !this.state.quizSettings.selectAllQuestions && !this.state.quizSettings.differentQuestionForLearners && this.isSaveOperationAllowed()) {
            previewQuestionButton = (
                <AppButton
                    disabled={!this.props.editable || this.state.quizSettings.selectedQuestionCollection.length == 0}
                    buttonLabel="Preview Questions" buttonIconCls="icon-okay"
                    clickHandler={this.renderQuestionToPreview}/>
            );
        }
        return (
            <ul className="quiz-settings-section">
                <li className="list-item not-clickable settings-section-item">
                    <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                               cls="enabled-status"
                                               checked={!this.state.quizSettings.differentQuestionForLearners && !this.state.quizSettings.shouldJumbleQuestion}
                                               onCheckboxChange={this.jumbleQuestionForParticipant}/>
                    <div className="section-text">
                        {S.getLocaleText("quizView.quizSettings.sameQuestionSameOrder")}
                        {!this.state.quizSettings.differentQuestionForLearners && !this.state.quizSettings.shouldJumbleQuestion ? previewQuestionButton : ""}
                    </div>
                </li>
                <li className="list-item not-clickable settings-section-item">
                    <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                               cls="enabled-status"
                                               checked={!this.state.quizSettings.differentQuestionForLearners && this.state.quizSettings.shouldJumbleQuestion}
                                               onCheckboxChange={this.jumbleQuestionForParticipant}/>
                    <div className="section-text">
                        {S.getLocaleText("quizView.quizSettings.sameQuestionDifferentOrder")}
                        {!this.state.quizSettings.differentQuestionForLearners && this.state.quizSettings.shouldJumbleQuestion ? previewQuestionButton : ""}
                    </div>
                </li>
                {differentQuestionsForLearnerOption}
            </ul>
        );
    },

    displayAiProctoringSetting: function () {
        return <div className="quiz-proctoring-setting">
            <div
                className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.enableAiProctoringMsg")}</div>
            <div className="side-by-side">
                <div className="input-item quiz-checkbox">
                    <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                               cls="enabled-status"
                                               checked={this.state.quizSettings.isProctoredQuiz}
                                               onCheckboxChange={this.setQuizproctoredValue} data={"-1"}/>
                    {S.getLocaleText("quizView.quizSettings.proctoredQuizSetting")}
                </div>
            </div>
        </div>
    },

    displayQuizRandomisationSettings: function () {
        var totalQuestionNumber = this.props.questions.length;
        var questionBreakdownDiv = "";
        if (!this.state.quizSettings.shouldDisplayAllQuestionsToLearner()) {
            questionBreakdownDiv = (
                <div>
                    <div className="form-heading small-heading">How do you want to select the questions</div>
                    <div className="side-by-side">
                        <div className="input-item quiz-checkbox">
                            <SkilltronUI.util.Checkbox
                                disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                cls="enabled-status"
                                checked={this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()}
                                data={Skilltron.model.quiz.QuizSettings.RandomisedState.SECTION_DIFFICULTY_BOTH}
                                onCheckboxChange={this.setQuestionSelectionBasedOn}/>
                            <div>{S.getLocaleText("quizView.quizSettings.bySectionAndDifficulty")}</div>
                        </div>
                        <div className="input-item quiz-checkbox">
                            <SkilltronUI.util.Checkbox
                                disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                cls="enabled-status"
                                checked={!this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()}
                                data={Skilltron.model.quiz.QuizSettings.RandomisedState.DIFFICULTY_ONLY}
                                onCheckboxChange={this.setQuestionSelectionBasedOn}/>
                            <div>{S.getLocaleText("quizView.quizSettings.byDifficulty")}</div>
                        </div>
                    </div>
                    {this.renderBreakdownOptions()}
                </div>
            );
        }
        return (
            <div className="quiz-randomisation-setting">
                <div
                    className="form-heading small-heading">{S.getLocaleText("quizView.quizSettings.questionsForLearnerMessage")}</div>
                <div className="side-by-side">
                    <div className="input-item quiz-checkbox">
                        <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                                   cls="enabled-status"
                                                   checked={this.state.quizSettings.selectAllQuestions}
                                                   onCheckboxChange={this.setQuestionSelectionStatus}/>
                        {S.getLocaleText("quizView.quizSettings.selectAll")}
                    </div>
                    <div className="input-item quiz-checkbox">
                        <SkilltronUI.util.Checkbox disabled={!this.props.editable || !this.props.toAllowSettingsChange}
                                                   cls="enabled-status"
                                                   checked={!this.state.quizSettings.selectAllQuestions}
                                                   onCheckboxChange={this.setQuestionSelectionStatus}/>
                        {S.getLocaleText("quizView.quizSettings.selectSubset")}
                    </div>
                </div>
                {questionBreakdownDiv}
            </div>
        );
    },

    setQuestionSelectionBasedOn: function (isChecked, e, randomisedState) {
        var settings = this.state.quizSettings;
        settings.setRandomisedSelection(randomisedState);
        this.setState({
            quizSettings: settings
        });
    },

    changeQuestionToLaunchValue: function (value, id) {
        var filterCriteriaCollection = this.state.quizSettings.questionBreakdown;
        var criteriaItem = filterCriteriaCollection.find(function (obj) {
            return (obj.id == id);
        });
        // if already present
        if (criteriaItem) {
            criteriaItem.value = value;
        } else {
            filterCriteriaCollection.push(
                {
                    id: id,
                    value: value
                }
            )
        }
        this.state.quizSettings.questionBreakdown = filterCriteriaCollection;
        this.calculatedSubsetOfQuestions();
        this.setState({quizSettings: this.state.quizSettings});
    },

    setSectionDifficultyBreakdownValue: function (value, difficultyLevel, sectionId) {
        var filterCriteriaCollection = this.state.quizSettings.questionBreakdown;
        var criteriaItem = filterCriteriaCollection.find(function (obj) {
            return (obj.id == sectionId);
        });

        if (criteriaItem) {
            var difficultyLevelBreakdown = criteriaItem.valueCollection.find(function (difficultyLevelBreakdown) {
                return difficultyLevelBreakdown.id === difficultyLevel;
            });
            if (difficultyLevelBreakdown) {
                difficultyLevelBreakdown.value = value;
            } else {
                criteriaItem.valueCollection.push({
                    id: difficultyLevel,
                    value: value
                });
            }
        } else {
            filterCriteriaCollection.push(
                {
                    id: sectionId,
                    valueCollection: [{
                        id: difficultyLevel,
                        value: value
                    }]
                }
            );
        }
        this.state.quizSettings.questionBreakdown = filterCriteriaCollection;
        this.calculatedSubsetOfQuestions();
        this.setState({quizSettings: this.state.quizSettings});
    },

    renderBreakdownOptions: function () {
        var me = this;
        if (this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()) {
            var sectionListing = this.props.questions.groupBy(function (questionItem) {
                return questionItem?.sectionId;
            }).map(function (sectionItem) {
                return sectionItem.key.replace(/['"]+/g, '');
            });

            var difficultyLevelInput = sectionListing.map(function (sectionId) {
                var breakDownListing = this.getBreakdownValue(sectionId);
                var difficultyLevelSection = this.state.quizSettings.markingScheme.map(function (markingSchemeItem) {
                    var maxValue = this.getDifficultyMaxValueForSection(sectionId, markingSchemeItem.difficultyLevelId);
                    var previousValue;
                    previousValue = breakDownListing.find(function (item) {
                        return (item.id === markingSchemeItem.difficultyLevelId);
                    });
                    return (
                        <div key={markingSchemeItem.difficultyLevelId} className={"section-label"}>
                            <SkilltronUI.util.ActionInput
                                onChange={function (value) {
                                    me.setSectionDifficultyBreakdownValue(value, markingSchemeItem.difficultyLevelId, sectionId)
                                }}
                                ctrCls="level-breakdown"
                                allowOnlyNumbers={true}
                                value={(previousValue) ? previousValue.value : 0}
                                validationFunction={function (value) {
                                    return (value <= maxValue);
                                }}
                                focused={true}
                                readonly={!this.props.toAllowSettingsChange}
                            >
                            </SkilltronUI.util.ActionInput>
                            /{maxValue}
                        </div>
                    );
                }, this);
                const sectionName = me.props.questions?.find(q => q?.sectionId == sectionId)?.sectionName;
                // {this.renderIsValidSectionBreakdown(sectionName,0)}
                return (
                    <li key={sectionName} className="side-by-side difficulty-level-breakdown">
                        <div className="section-label">
                            {sectionName}
                        </div>
                        {difficultyLevelSection}
                    </li>
                );
            }, this);

            var difficultyLevelHeader = this.state.quizSettings.markingScheme.map(function (markingSchemeItem) {
                return (
                    <div className="level-breakdown" key={markingSchemeItem.difficultyLevelId}>
                        {S.getLocaleText("quizView.quizSettings.noOfQuestions").format(markingSchemeItem.difficultyLevelName)}
                    </div>
                );
            });
            return (
                <ul className="questions-breakdown-collection quiz-settings-section">
                    <li key={-1} className="side-by-side difficulty-level-breakdown header">
                        <div className="section-label">{S.getLocaleText("quizView.quizSettings.sectionNameLabel")}</div>
                        {difficultyLevelHeader}
                    </li>
                    {difficultyLevelInput}
                </ul>
            );
        } else {

            var difficultyListing = this.props.questions.groupBy(function (questionItem) {
                return questionItem.difficultyLevel;
            });

            var difficultyLevelInput = this.state.quizSettings.markingScheme.map(function (markingSchemeItem) {
                var breakDownValue = this.getBreakdownValue(markingSchemeItem.difficultyLevelId);
                var selectedDifficultyItem = difficultyListing.find(function (difficultyItem) {
                    return (parseInt(difficultyItem.key) === markingSchemeItem.difficultyLevelId);
                });
                var difficultyMaxValue = 0;
                if (selectedDifficultyItem) {
                    difficultyMaxValue = selectedDifficultyItem.values.length;
                }

                return (
                    <li key={markingSchemeItem.difficultyLevelId} className="side-by-side difficulty-level-breakdown">
                        <div className="difficulty-label-cell">{markingSchemeItem.difficultyLevelName}</div>
                        <div className="difficulty-value-cell">
                            <SkilltronUI.util.ActionInput
                                onChange={function (value) {
                                    me.changeQuestionToLaunchValue(value, markingSchemeItem.difficultyLevelId)
                                }}
                                ctrCls="level-breakdown"
                                allowOnlyNumbers={true}
                                value={breakDownValue}
                                validationFunction={function (value) {
                                    return (value <= difficultyMaxValue);
                                }}
                                focused={true}
                                readonly={!this.props.toAllowSettingsChange}
                            />
                            /{difficultyMaxValue}
                            {this.renderIsValidDifficultyBreakdown(markingSchemeItem.difficultyLevelId, breakDownValue)}
                        </div>
                    </li>
                );
            }, this);
            return (
                <ul className="questions-breakdown-collection quiz-settings-section">
                    <li key={-1} className="side-by-side difficulty-level-breakdown header">
                        <div
                            className="difficulty-label-cell">{S.getLocaleText("quizView.quizSettings.accrossDifficulty")}</div>
                        <div
                            className="difficulty-value-cell">{S.getLocaleText("quizView.quizSettings.noQuestion")}</div>
                    </li>
                    {difficultyLevelInput}
                </ul>
            );
        }
    },

    getDifficultyMaxValueForSection: function (sectionId, difficultyLevel) {
        var sectionListing = this.props.questions.groupBy(function (questionItem) {
            return questionItem.sectionId;
        });

        var sectionItem = sectionListing.find(function (sectionItem) {
            return sectionItem.key.replace(/['"]+/g, '') == sectionId;
        });

        var difficultyListing = sectionItem.values.groupBy(function (questionItem) {
            return questionItem.difficultyLevel;
        });
        var selectedDifficultyItem = difficultyListing.find(function (difficultyItem) {
            return (parseInt(difficultyItem.key) === difficultyLevel);
        });

        if (selectedDifficultyItem) {
            return selectedDifficultyItem.values.length;
        }
        return 0;
    },

    getBreakdownValue: function (id) {
        var filterCriteriaCollection = this.state.quizSettings.questionBreakdown;

        var criteriaItem = filterCriteriaCollection.find(function (obj) {
            return (obj.id == id);
        });
        if (criteriaItem) {
            if (this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()) {
                if (criteriaItem.valueCollection) {
                    return criteriaItem.valueCollection;
                } else {
                    return [];
                }
            } else {
                return criteriaItem.value;
            }
        } else {
            if (this.state.quizSettings.isRandomisedOnSectionsAndDifficulty()) {
                return [];
            }
            return 0;
        }
    },

    renderIsValidSectionBreakdown: function (sectionName, breakDownValue) {
        var sectionListing = this.props.questions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });
        var selectedSection = sectionListing.find(function (sectionItem) {
            return (sectionItem.key.replace(/['"]+/g, '') === sectionName);
        });
        if (breakDownValue <= selectedSection.values.length) {
            return "";
        } else {
            return (
                <AppIcon iconCls="icon-alert" ctrCls="validity-indicator"/>
            );
        }
    },

    renderIsValidDifficultyBreakdown: function (difficultyLevel, breakDownValue) {
        var difficultyListing = this.props.questions.groupBy(function (questionItem) {
            return questionItem.difficultyLevel;
        });
        var selectedDifficultyItem = difficultyListing.find(function (difficultyItem) {
            return (parseInt(difficultyItem.key) === difficultyLevel);
        });
        var maxAllowed = 0;
        if (selectedDifficultyItem) {
            maxAllowed = selectedDifficultyItem.values.length;
        }
        if (breakDownValue <= maxAllowed) {
            return "";
        } else {
            return (
                <AppIcon iconCls="icon-alert" ctrCls="validity-indicator"/>
            );
        }
    },

    calculatedSubsetOfQuestions: function () {
        var selectedQuestionIds = this.state.quizSettings.getSelectedQuestionIds(this.props.questions);
        this.state.quizSettings.selectedQuestionCollection = selectedQuestionIds;
        this.state.quizSettings.setQuestionCount(this.state.quizSettings.selectedQuestionCollection.length);
    },

    createQuizSettingsMirror: function (quizSettings) {
        return quizSettings.clone();
    },

    isSaveNeeded: function () {
        return ((JSON.stringify(this.state.quizSettings) !== JSON.stringify(this.state.quizSettingsMirror)));
    }

});
