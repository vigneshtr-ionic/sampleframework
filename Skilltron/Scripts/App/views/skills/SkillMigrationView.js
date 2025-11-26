import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

const SkillMigrationView = React.createClass({
    propTypes: {
        skillId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired,
        onCancel: React.PropTypes.func,
        skillData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onSuccess: React.PropTypes.func,
        toFetchSkillFamilies: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onSuccess: Utils.emptyFn,
            isCloningMode: false,
            toFetchSkillFamilies: false
        };
    },

    getInitialState: function () {
        return {
            destinationPrograms: [],
            selectedProgramId: 0,
            displayConfirmationPopup: false,
            viewState: 1, //1 - Program dropdown , 2 - success message  screen
        };
    },

    componentDidMount: function () {
        var me = this;
        var queryParams = {
            limit: -1,
            order: Skilltron.model.SortOrder.ASC,
            createdBy: 'me',
            toFetchSkillFamilies: this.props.toFetchSkillFamilies
        };
        var params =Skilltron.app.AppHelper.getJoinQueryString(queryParams);
        var apiToCall = "api/program/getProgramsForTrainer?{0}".format(params);
        Skilltron.app.AppHelper.showLoadingMask({text: this.props.toFetchSkillFamilies ? S.getLocaleText("skillsView.listing.fetchingSkillFamilyMsg") : S.getLocaleText("common.clone.fetchingProgramsMessageForMove")});
        var getProgramsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);

                if (result.programs && result.programs.length > 0) {
                    var programs = result.programs.filter(function (programItem) {
                        return (programItem.programId !== me.props.skillData.programId);
                    });
                    if(programs.length > 0) {
                        me.setState({destinationPrograms: programs});
                    } else {
                        me.setState({viewState: 4});
                    }
                } else  {
                    me.setState({viewState: 4});
                }
            }
        });
        getProgramsOperation.submitRequest();
    },

    render: function () {
        var popupTitle = this.props.toFetchSkillFamilies ? S.getLocaleText("skillsView.listing.moveSkill") : S.getLocaleText( "common.clone.moveSkill");
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view full-app-overlay">
                <div className="view-container">
                    <div className="journey-planner-header">
                        <AppIcon iconCls={"icon-whiteboard"} ctrCls="journey-planner-icon"/>
                        <div className="title">{popupTitle}</div>
                    </div>

                    {this.renderViewState()}
                    <AppButton buttonCls="close-popup secondary-button"
                               clickHandler={this.props.onCancel}
                               buttonData={true}
                               buttonIconCls="icon-close-delete"/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    renderViewState: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                var programOptions = this.state.destinationPrograms.map(function (programItem) {
                    return {
                        value: programItem.programId,
                        label: "{0}".format(programItem.name)
                    };
                });
                // Sorting skill  options in alphabetical order
                programOptions.sort(function (s1, s2) {
                    if (s1.label.toLowerCase() > s2.label.toLowerCase()) {
                        return 1;
                    } else if (s1.label.toLowerCase() < s2.label.toLowerCase()) {
                        return -1;
                    } else {
                        return 0;
                    }
                });
                var selectedProgram = programOptions.find(function (item) {
                    return item.value === this.state.selectedProgramId;
                }, this);
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container dropdown-container">
                            <div className="input-item">
                                <div
                                    className="input-label-item skill-label">{this.props.toFetchSkillFamilies ? S.getLocaleText("common.skillFamily.singular") : S.getLocaleText("common.program")}</div>
                                <div className="half-width">
                                    <div className="dropdown-input skill-dropdown">
                                        <SelectControl
                                            onChange={this.selectProgram}
                                            value={selectedProgram}
                                            placeholder={this.props.toFetchSkillFamilies ? S.getLocaleText("skillsView.listing.selectSkillFamily") : S.getLocaleText("common.clone.selectProgram")}
                                            options={programOptions}/>
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.cancelButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonData={false}
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.props.onCancel}
                            />
                            <AppButton buttonLabel="common.apply"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       disabled={this.state.selectedProgramId === 0}
                                       clickHandler={this.executeMigrationOperation}
                            />
                        </div>
                    </div>
                );

                break;
            case 2:
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container">
                            {this.props.toFetchSkillFamilies ? S.getLocaleText("common.clone.pureSkillMoveSuccess") : S.getLocaleText("common.clone.skillMoveSuccess")}
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.okayButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.onSuccess}/>

                        </div>
                    </div>

                );
                break;
            case 4:
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container">
                            {this.props.toFetchSkillFamilies ? S.getLocaleText("skillsView.listing.emptySkillFamilyMsg") : S.getLocaleText("common.clone.noAuthorizedPrograms")}
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.okayButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.props.onCancel}/>

                        </div>
                    </div>
                );
                break;
            default:
        }
        return toRender;
    },

    selectProgram: function (toSelect) {
        if (toSelect) {
            this.setState({selectedProgramId: toSelect.value});
        } else {
            this.setState({selectedProgramId: 0});
        }
    },

    executeMigrationOperation: function () {
        if(this.state.selectedProgramId > 0) {
            var me = this;
            me.props.setRefreshProgram({refreshProgram: true});
            Skilltron.app.AppHelper.showLoadingMask({text:S.getLocaleText("common.clone.movingSkill")});
            var executeMigrationOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/moveSkill?programId={0}&skillId={1}".format(me.state.selectedProgramId, me.props.skillId)),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                callback: function (data) {
                    var result = JSON.parse(data);
                    me.setState({
                        viewState: 2
                    })
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            });
            executeMigrationOperation.submitRequest();
        }
    },

    onSuccess: function () {
        var selectedProgram = this.state.destinationPrograms.find(function (skill) {
            return skill.skillId === this.state.selectedProgramId;
        }, this);
        this.props.onSuccess(0, selectedProgram);
    },
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data))
})

SkilltronUI.view.skills.SkillMigrationView = connect(null, mapDispatchToProps)(SkillMigrationView);
