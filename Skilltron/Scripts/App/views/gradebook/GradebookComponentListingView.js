Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.GradebookComponentListingView = React.createClass({

    propTypes: {
        gradebook: React.PropTypes.object,
        onGradebookParameterChange: React.PropTypes.func,
        lessonCollection: React.PropTypes.array,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        programData: React.PropTypes.object,
        courseData: React.PropTypes.object,
        onGradebookParameterChange: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            batchCollection: [],
            lessonCollection: [],
            onGradebookParameterChange: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 = component listing and 2 = component detail
            selectedGradebookComponent: null,
            activityCollection: [],
            liveQuizCollection: []
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.gettingActivitiesLabel")
        });

        var me = this;
        var skillId = this.props.gradebook.courseId;
        var saveGradebookComponentOpertion = new Heuristix.AjaxCaller({
            serviceUrl: "{0}?skillId={1}".format(Skilltron.app.AppHelper.getServerUrl("api/gradebook/getLaunchedActivitiesUnderSkill"), skillId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityCollection = JSON.parse(data);
                me.setState({activityCollection: activityCollection});
            }
        });
        saveGradebookComponentOpertion.submitRequest();


        /*var getLaunchedActivityInsideLiveClassOperation = new Heuristix.AjaxCaller({
            serviceUrl: "{0}?skillId={1}".format(Skilltron.app.AppHelper.getServerUrl("api/gradebook/getLaunchedLiveClassesUnderSkill"), skillId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityCollection = JSON.parse(data);
                me.setState({liveQuizCollection: activityCollection});
            }
        });
        getLaunchedActivityInsideLiveClassOperation.submitRequest();*/

    },

    render: function () {
        var toRender = "";
        var me = this;
        switch (this.state.viewState) {
            case 1:
                if (this.props.gradebook.gradebookComponents.length === 0) {
                    toRender = (
                        <SkilltronUI.util.EmptyDataView ctrCls="empty-gradebook-components"
                                                        displayMsg={S.getLocaleText("gradebookView.defineAssessmentMsg")}
                                                        iconCls="icon-manage-activities"
                                                        displayAddBtn={true}
                                                        onAdd={this.addEmptyComponent}/>
                    );
                } else {
                    var totalWeightage = 0;
                    var componentCollection = [], componentSerialNumber = 1;
                    this.props.gradebook.gradebookComponents.map(function (componentItem, i) {
                        if (componentItem.isSubComponent()) {
                            return;
                        }
                        totalWeightage += componentItem.weightage;
                        componentCollection.push(
                            <li className="component-row clickable-row" key={i}>
                                <div className="component-cell col-xs-1">{componentSerialNumber}</div>
                                {this.renderComponentDetail(componentItem)}
                                <div className="component-cell col-xs-3">
                                    {"{0}%".format(componentItem.weightage)}
                                </div>
                            </li>
                        );
                        componentSerialNumber++;
                    }, this);

                    if (componentCollection.length > 0) {
                        componentCollection.push(
                            <li className="component-row" key="-1">
                                <div className="component-cell col-xs-9"/>
                                <div className="component-cell col-xs-3">
                                    <div className="component-title">{"{0}%".format(totalWeightage)}</div>
                                </div>
                            </li>
                        );
                    }
                    toRender = (
                        <div className="step-content-view">
                            <ul className="data-input-form component-table  col-md-offset-3 col-md-6">
                                <div className="component-header-row">
                                    <div className="col-xs-1">{S.getLocaleText("gradebookView.serialNumberLabel")}</div>
                                    <div className="col-xs-8">{S.getLocaleText("gradebookView.nameLabel")}</div>
                                    <div className="col-xs-3">{S.getLocaleText("gradebookView.weightPercentageLabel")}</div>
                                </div>
                                {componentCollection}
                            </ul>
                            <div className="button-ctr col-md-offset-3 col-md-6">
                                <AppButton
                                    buttonLabel={S.getLocaleText("gradebookView.addNewComponent")}
                                    buttonIconCls="icon-add"
                                    buttonCls="action"
                                    clickHandler={this.addEmptyComponent}/>
                            </div>
                        </div>
                    );
                }

                break;
            case 2:
                toRender = (
                    <SkilltronUI.view.gradebook.GradebookComponentDefinition
                        gradebook={this.props.gradebook}
                        selectedGradebookComponent={this.state.selectedGradebookComponent}
                        activityCollection={this.state.activityCollection}
                        liveQuizCollection={this.state.liveQuizCollection}
                        onCancel={this.goToComponentListing}
                        onSave={this.goToComponentListing}
                        onComponentChange={function (toUpdate) {
                            me.setState({selectedGradebookComponent: toUpdate});
                        }}
                    />
                );
                break;
        }
        return toRender;
    },

    goToComponentListing: function () {
        this.setState({
            viewState: 1,
            selectedGradebookComponent: null
        }, this.props.onGradebookParameterChange);
    },


    renderComponentDetail: function (gradebookComponentItem) {
        var componentTypeTitle = "", componentName = "";
        switch (gradebookComponentItem.componentType) {
            case Skilltron.model.GradebookComponent.ComponentTypes.HOMEACTIVITY:
                componentTypeTitle = S.getLocaleText("gradebookView.homeActivityTitle"); // For K12 add in-class in the word
                break;
            case Skilltron.model.GradebookComponent.ComponentTypes.CUSTOMACTIVITY:
                componentTypeTitle = S.getLocaleText("gradebookView.customActivityTitle");
                break;
            case Skilltron.model.GradebookComponent.ComponentTypes.CUSTOMWITHSUBCOMPONENT:
                componentTypeTitle = S.getLocaleText("gradebookView.customActivityWithSubcomponents");
                break;
            case Skilltron.model.GradebookComponent.ComponentTypes.LIVEQUIZACTIVITY:
                componentTypeTitle = S.getLocaleText("gradebookView.liveQuizActivityTitle");
                break;
            default:

        }
        componentName = gradebookComponentItem.componentInfo && gradebookComponentItem.componentInfo.name;
        var me = this;
        return (
            <div className="col-xs-8 component-cell component-detail" onClick={function () {
                me.editComponent(gradebookComponentItem)
            }}>
                <div className="component-title">
                    {gradebookComponentItem.getComponentName()}
                </div>
                <div className="component-sub-title">
                    {componentTypeTitle}
                </div>
            </div>
        );
    },

    editComponent: function (toSelectComponent) {
        this.setState({
            selectedGradebookComponent: toSelectComponent,
            viewState: 2
        });
    },

    isWeightageSummationIncorrect: function () {
        var totalWeightage = 0;
        this.props.gradebook.gradebookComponents.forEach(function (component) {
            totalWeightage += component.getWeightage();
        });
        return (totalWeightage !== 100);
    },

    addEmptyComponent: function () {
        var newlyAddedComponent = this.props.gradebook.addEmptyComponent();
        this.setState({
            viewState: 2,
            selectedGradebookComponent: newlyAddedComponent
        });
    }


});
