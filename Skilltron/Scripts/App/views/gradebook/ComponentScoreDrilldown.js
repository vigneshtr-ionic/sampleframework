Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.ComponentScoreDrilldown = React.createClass({
    propTypes: {
        gradebook: React.PropTypes.object,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        scoreData: React.PropTypes.object,
        selectedComponentId: React.PropTypes.number,
        isToolTipView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            ctrCls: "",
            scoreData: null,
            isToolTipView: false
        };
    },

    render: function () {
        var selectedComponent = this.getSelectedComponent(), header = "", buttonContainer = "";
        if (!this.props.isToolTipView) {
            header = (
                <div className="text-center form-heading component-drilldown-heading">
                    {"Drilldown for {0} - {1}".format(selectedComponent.name, this.props.scoreData.name)}
                </div>
            );
            buttonContainer = (
                <div className="button-ctr col-md-offset-3 col-md-6">
                    <AppButton buttonLabel="Go back to Listing"
                               clickHandler={this.props.onCancel}
                               buttonCls="save-gradebook"
                               buttonIconCls="icon-back"/>
                </div>
            );
        }
        return (
            <div className={"search-widget gradebook-student-drilldown {0}".format(this.props.ctrCls)}>
                <div
                    className="batch-scores-summary-chart-ctr data-input-form widget-grid-ctr col-md-offset-3 col-md-6">
                    {header}
                    {this.renderComponentListing()}
                </div>
                {buttonContainer}
            </div>
        );
    },

    renderComponentListing: function () {
        var componentScoreList = [], totalScore = 0;
        var selectedComponent = this.getSelectedComponent();

        if (selectedComponent) { // selectedComponent record can be null
            if (selectedComponent.isCustomComponentWithSubComponents() || selectedComponent.isCustomComponent()) {
                var subComponentCollection = this.props.scoreData.getAllSubcomponentScores(selectedComponent.componentId);
                var validSubComponentCount = 0;
                subComponentCollection.forEach(function (item, i) {
                    var scoreValue = item.getScore();
                    if (typeof scoreValue !== "string" && scoreValue !== null && item.scoreMetaData !== "[]" && item.scoreMetaData !== "[\"\"]") {
                        var componentPercentScore = this.computePercentage(scoreValue, item.getComponentMaxPoint());
                        totalScore += componentPercentScore;
                        validSubComponentCount++;
                        componentScoreList.push(
                            <li className="data-row not-selectable " key={i + 2}>
                                <div className="row-item col-xs-6">
                                    <div className="component-title">
                                        {item.name}
                                    </div>
                                </div>
                                {
                                    !this.props.isToolTipView &&
                                    <div className="row-item col-xs-3">
                                        <SkilltronUI.util.ProgressDisplayElement
                                            value={componentPercentScore}
                                            progressElementType="Line"
                                            setCompletionAccents={true}
                                            ctrCls="score-percent"
                                            identifier={"{0}".format(i + 2)}
                                        />
                                    </div>
                                }
                                <div
                                    className="row-item score-text col-xs-3">{"(Score: {0}/{1} )".format(scoreValue, item.getComponentMaxPoint())}
                                </div>
                            </li>
                        );
                    } else {
                        componentScoreList.push(
                            <li className="data-row not-selectable " key={i + 2}>
                                <div className="row-item col-xs-6">
                                    <div className="component-title">
                                        {item.name}
                                    </div>
                                </div>
                                <div className="row-item col-xs-3">
                                    Not Graded
                                </div>
                            </li>
                        );
                    }

                }, this);

                if (selectedComponent.isCustomComponentWithSubComponents()) {
                    componentScoreList.push(
                        <li className="data-row not-selectable " key={1}>
                            <div className="row-item col-xs-6">
                                <div className="component-title">
                                    Average Score
                                </div>
                            </div>
                            {
                                (this.props.isToolTipView)
                                    ?
                                    <div>
                                        {"{0} Score".format((validSubComponentCount > 0) ? totalScore / validSubComponentCount : 0)}
                                    </div>
                                    :
                                    <div className="row-item col-xs-3">
                                        <SkilltronUI.util.ProgressDisplayElement
                                            value={(validSubComponentCount !== 0) ? (totalScore / validSubComponentCount) : 0}
                                            progressElementType="Line"
                                            setCompletionAccents={true}
                                            ctrCls="score-percent"
                                            identifier={"{0}".format(1)}
                                        />
                                    </div>
                            }

                        </li>
                    );
                }

                if (validSubComponentCount !== 0) {
                    totalScore = (totalScore / validSubComponentCount) * selectedComponent.getWeightage() / 100;
                }
            } else {
                var item = selectedComponent;
                var componentPercentScore = this.computePercentage(item.getScore(), item.getComponentMaxPoint());
                totalScore = (componentPercentScore * item.getWeightage() / 100);
                componentScoreList.push(
                    <li className="data-row not-selectable " key={item.componentId}>
                        <div className="row-item col-xs-6">
                            <div className="component-title">
                                {item.name}
                            </div>
                        </div>
                        {
                            (!this.props.isToolTipView) &&
                            <div className="row-item col-xs-3">
                                <SkilltronUI.util.ProgressDisplayElement
                                    value={componentPercentScore}
                                    progressElementType="Line"
                                    setCompletionAccents={true}
                                    ctrCls="score-percent"
                                    identifier={"{0}".format(item.componentId)}
                                />
                            </div>
                        }

                        <div
                            className="row-item score-text col-xs-3">{"(Score: {0}/{1} )".format(item.getScore(), item.getComponentMaxPoint())}
                        </div>
                    </li>
                );
            }
            var totalScorePercentage = Math.round(totalScore * 100) / selectedComponent.getWeightage();
            totalScore = Math.round(totalScore * 100) / 100;
            return (
                <ul className="widget-grid">
                    {/*<li className="header-row not-selectable " key={0}>
                    <div className="row-item col-xs-12">
                            <div className="component-title">
                                {"Drilldown for {0} - {1}".format(selectedComponent.name,this.props.scoreData.name)}
                            </div>
                    </div>
                </li>*/}
                    {componentScoreList}
                    <li className="data-row not-selectable " key={0}>
                        <div className="row-item col-xs-6">
                            <div className="component-title">
                                Activity Score
                            </div>
                            <div>
                                {"(Weightage to {0}%)".format(selectedComponent.getWeightage())}
                            </div>
                        </div>
                        {
                            (!this.props.isToolTipView) ?
                                <div className="row-item col-xs-3">
                                    <SkilltronUI.util.ProgressDisplayElement
                                        value={totalScorePercentage}
                                        progressElementType="Line"
                                        setCompletionAccents={true}
                                        ctrCls="score-percent"
                                        identifier={"0"}
                                    />
                                </div>
                                :
                                <div>
                                    {"Total Score :{0}".format(totalScore)}
                                </div>
                        }

                    </li>
                </ul>
            );
        }
    },

    getSelectedComponent: function () {
        var selectedComponent = this.props.scoreData.studentScores.find(function (componentItem) {
            return (componentItem.componentId === this.props.selectedComponentId);
        }, this);

        return selectedComponent;
    },

    computePercentage: function (score, maxPoints) {
        return maxPoints !== 0 ? ((score / maxPoints) * 100) : 0;
    },

    computeWeightedPercentage: function (score, maxPoints, weightage) {
        return maxPoints !== 0 ? ((score / maxPoints) * weightage) : 0;
    }

});
