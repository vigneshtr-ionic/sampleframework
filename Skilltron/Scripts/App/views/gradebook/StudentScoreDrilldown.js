Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.StudentScoreDrilldown = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        gradebook: React.PropTypes.object,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        courseId: React.PropTypes.number,
        scoreData: React.PropTypes.object,
        gradeConfiguration: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            ctrCls: "",
            scoreData: null,
            gradeConfiguration: []
        };
    },

    getInitialState: function () {
        return {
            scoreData: null,
            displayCertificate: false,
            fetchingCertificate: false,
            certificateUrl: ""
        };
    },

    componentDidMount: function () {
        if (!this.props.scoreData) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("gradebookView.gettingYouScoresLabel")
            });
            var gradeSettings = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION);
            var me = this;
            var getGradebookScoreOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/getGradebookScoreForGivenStudent/{0}/{1}".format(this.props.gradebook.gradebookId, this.props.user.userId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var scoreData = JSON.parse(responseText);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        scoreData: new Skilltron.model.StudentGradebookRecord(scoreData),
                        gradeSettings: JSON.parse(gradeSettings).gradeConfiguration
                    });
                }
            });

            getGradebookScoreOperation.submitRequest();
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                scoreData: this.props.scoreData,
                gradeSettings: this.props.gradeConfiguration
            });
        }


    },


    showFetchingMessage: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls={this.props.ctrCls}
                                                displayMsg={S.getLocaleText("gradebookView.fetchingYourScoreLabel")}
                                                iconCls="icon-manage-activities"/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView
                ctrCls="grade-book-view position-relative v-span-viewport-below-top-bar gr-full-width"
                displayMsg={S.getLocaleText("gradebookView.notAvailableMsg")}
                iconCls="icon-manage-activities"/>
        );
    },

    showData: function () {
        var viewCertificateBtn = "";
        if (this.props.gradebook.isCertificatePublished) {
            viewCertificateBtn = <AppButton buttonLabel={"gradebookView.viewCertificateLabel"}
                                            clickHandler={this.viewCertificate}
                                            disabled={this.state.scoreData.isAnyGradebookComponentsPending()}
                                            buttonCls="save-gradebook"
                                            buttonIconCls=""/>;
        }
        if (this.state.displayCertificate) {
            var gradeValue = this.getStudentGrade();
            return <SkilltronUI.view.gradebook.StudentGradebookCertificate courseId={this.props.courseId}
                                                                           gradeBookId={this.props.gradebook.gradebookId}
                                                                           onHideCertificate={this.hideCertificate}
                                                                           studentGrade={gradeValue}/>
        }
        return (
            <div className={"search-widget gradebook-student-drilldown {0}".format(this.props.ctrCls)}>
                <div
                    className="batch-scores-summary-chart-ctr data-input-form widget-grid-ctr col-md-offset-3 col-md-6">
                    <div className="text-center form-heading">
                        {S.getLocaleText("gradebookView.progressReportLabel").format(this.props.gradebook.name, this.state.scoreData.name)}
                    </div>
                    {this.renderComponentListing()}
                </div>
                <div className="button-ctr col-md-offset-3 col-md-6">
                    <AppButton buttonLabel={"gradebookView.goBackLabel"}
                               clickHandler={this.props.onCancel}
                               buttonCls="save-gradebook"
                               buttonIconCls="icon-back"/>
                    {viewCertificateBtn}
                </div>
            </div>
        );
    },

    viewCertificate: function () {
        this.setState({
            displayCertificate: true
        });
    },

    hideCertificate: function () {
        this.setState({
            displayCertificate: false
        });
    },

    renderComponentListing: function () {
        var componentScoreList = [], totalScore = 0;
        var gradeFilterScores = this.state.scoreData.getGradedComponents();
        var isAnyGradebookComponentsPending = this.state.scoreData.isAnyGradebookComponentsPending();
        gradeFilterScores.forEach(function (componentItem) {
            // componentScoreList.push(componentItem.name);
            if (!componentItem.isSubComponent()) {
                // do something
                var componentScoreWeightedPercent = 0, componentWeightage = 0;
                var componentMaxpoint = 0, validSubComponentCount = 0;
                if (componentItem.isCustomComponentWithSubComponents() || componentItem.isCustomComponent()) {
                    // get all subComponents
                    var subComponentCollection = this.state.scoreData.getAllSubcomponentScores(componentItem.componentId);
                    subComponentCollection.forEach(function (subComponent) {
                        // weightage of parent component
                        componentMaxpoint += subComponent.getComponentMaxPoint();
                        var scoreValue = subComponent.getScore();
                        if (typeof scoreValue !== "string") {
                            validSubComponentCount++;
                            componentWeightage = componentItem.getWeightage();
                            componentScoreWeightedPercent += this.computeWeightedPercentage(scoreValue, subComponent.getComponentMaxPoint(), componentItem.getWeightage());
                        }
                    }, this);
                    if (validSubComponentCount > 0) {
                        componentScoreWeightedPercent = componentScoreWeightedPercent / validSubComponentCount;
                    }

                } else {
                    componentMaxpoint = componentItem.getComponentMaxPoint();
                    componentWeightage = componentItem.getWeightage();
                    componentScoreWeightedPercent = this.computeWeightedPercentage(componentItem.getScore(), componentItem.getComponentMaxPoint(), componentItem.getWeightage());
                }
                totalScore += componentScoreWeightedPercent;
                componentScoreList.push(
                    <li className="data-row not-selectable " key={componentItem.componentId}>
                        <div className="row-item col-xs-6">
                            <div className="component-title">
                                {componentItem.name}
                            </div>
                            <div>
                                {S.getLocaleText("gradebookView.maxWeightLabel").format(componentMaxpoint, componentItem.getWeightage())}
                            </div>
                        </div>
                        <div className="row-item col-xs-3">
                            <SkilltronUI.util.ProgressDisplayElement
                                textValue={componentScoreWeightedPercent.toFixed(2)}
                                value={(componentScoreWeightedPercent / componentWeightage) * 100}
                                progressElementType="Line"
                                setCompletionAccents={true}
                                ctrCls="score-percent"
                                identifier={"{0}".format(componentItem.componentId)}
                            />
                        </div>
                    </li>
                );
            }
        }, this);
        var totalScorePercent = this.state.scoreData.getStudentOverallScorePercent();
        var gradingInfoTxt = "", certificateViewInfo = "",
            certificateViewInfoTxt = S.getLocaleText("gradebookView.certificateViewInfoMsg");
        if (gradeFilterScores.length === 0) {
            gradingInfoTxt = S.getLocaleText("gradebookView.gradePerformanceMsg");
        } else if (isAnyGradebookComponentsPending) {
            gradingInfoTxt = S.getLocaleText("gradebookView.gradeVaryBasedOnPerformanceMsg");
        }
        if (isAnyGradebookComponentsPending) {
            certificateViewInfo = <span className="info-message">{certificateViewInfoTxt}</span>;
        }

        return (
            <ul className="widget-grid">
                <li className="header-row not-selectable " key={0}>
                    <div className="row-item col-xs-12">
                        <div className="component-title">
                            {S.getLocaleText("gradebookView.yourGradeLabel").format(this.getGradeValue(totalScorePercent))}
                        </div>
                        {gradingInfoTxt !== "" && <div
                            className={"grading-info {0}".format(isAnyGradebookComponentsPending ? "gradebook-pending-info" : "")}>
                            <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                            <div>
                                <span className="info-message">{gradingInfoTxt}</span>
                                {certificateViewInfo}
                            </div>
                        </div>}
                    </div>
                </li>
                <li className="data-row not-selectable " key={1}>
                    <div className="row-item col-xs-6">
                        <div className="component-title">
                            {S.getLocaleText("gradebookView.overAllScoreLabel")}
                        </div>
                    </div>
                    <div className="row-item col-xs-3">
                        {totalScorePercent > 0 ? <SkilltronUI.util.ProgressDisplayElement
                            value={totalScorePercent}
                            textValue={"{0}%".format(totalScorePercent.toFixed(1))}
                            progressElementType="Line"
                            setCompletionAccents={true}
                            ctrCls="score-percent"
                            identifier={"0"}
                        /> : "-"}
                    </div>
                </li>
                {componentScoreList}
            </ul>
        );
    },


    getStudentGrade: function () {
        var totalScore = 0, totalConsumedWeightage = 0;
        this.state.scoreData.studentScores.forEach(function (componentItem) {
            // componentScoreList.push(componentItem.name);
            if (!componentItem.isSubComponent()) {
                // do something
                var componentScoreWeightedPercent = 0, studentRawScore = 0;
                var componentMaxpoint = 0, validSubComponentCount = 0;
                if (componentItem.isCustomComponentWithSubComponents() || componentItem.isCustomComponent()) {
                    // get all subComponents
                    var subComponentCollection = this.state.scoreData.getAllSubcomponentScores(componentItem.componentId);
                    subComponentCollection.forEach(function (subComponent) {
                        // weightage of parent component
                        componentMaxpoint += subComponent.getComponentMaxPoint();
                        var scoreValue = subComponent.getScore();
                        if (typeof scoreValue !== "string") {
                            validSubComponentCount++;
                            totalConsumedWeightage += componentItem.getWeightage();
                            componentScoreWeightedPercent += this.computeWeightedPercentage(scoreValue, subComponent.getComponentMaxPoint(), componentItem.getWeightage());
                        }
                    }, this);
                    if (validSubComponentCount > 0) {
                        componentScoreWeightedPercent = componentScoreWeightedPercent / validSubComponentCount;
                    }

                } else {
                    componentMaxpoint = componentItem.getComponentMaxPoint();
                    totalConsumedWeightage += componentItem.getWeightage();
                    componentScoreWeightedPercent = this.computeWeightedPercentage(componentItem.getScore(), componentItem.getComponentMaxPoint(), componentItem.getWeightage());
                }
                totalScore += componentScoreWeightedPercent;
            }
        }, this);
        return this.getGradeValue((totalScore / totalConsumedWeightage) * 100);
    },

    computePercentage: function (score, maxPoints) {
        return maxPoints !== 0 ? ((score / maxPoints) * 100) : 0;
    },


    computeWeightedPercentage: function (score, maxPoints, weightage) {
        return maxPoints !== 0 ? ((score / maxPoints) * weightage) : 0;
    },

    getGradeValue: function (totalScore) {
        totalScore = Math.round(totalScore);
        var toSelectGrade = this.state.gradeSettings.find(function (gradeConfig) {
            return (totalScore >= gradeConfig.min && totalScore <= gradeConfig.max);
        });
        if (toSelectGrade) {
            return toSelectGrade.grade;
        }
        return ("-");
    },
});
