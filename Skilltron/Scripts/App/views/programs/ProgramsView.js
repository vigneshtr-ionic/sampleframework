import CorpProgramsView from "./CorpProgramsView";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewType: React.PropTypes.number,
        fromLogin: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            viewType: V.ProgramsViewTypes.DEFAULT,
            ctrCls: "v-span-viewport-below-top-bar gr-full-width",
            fromLogin: false
        };
    },

    getInitialState: function () {
        return {
            programInfo: null,
            programs: []
        };

    },

    componentDidMount: function () {
        var that = this;
        if (this.props.viewType === V.ProgramsViewTypes.PROGRAM_ADDITION) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        } else if (this.props.viewType === V.ProgramsViewTypes.PROGRAM_EDIT_VIEW) {
            var getProgramDetail = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getProgramData/{0}".format(this.props.programId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var programData = JSON.parse(responseText);
                    var program = new Skilltron.model.Program({
                        programId: programData.programId,
                        name: programData.name,
                        description: programData.description,
                        imageUrl: programData.imageUrl,
                        skillsCount: programData.skillsCount,
                        deliveryModel: programData.deliveryModel,
                        programCategoryId: programData.programCategoryId,
                        isAccessible: programData.isAccessible
                    });

                    that.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        programInfo: program
                    });
                }
            });
            getProgramDetail.submitRequest();
        } else {
            if (Skilltron.model.User.isTeacher(this.props.userContext)) {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    //Setting the state to loaded state to render Corp Programs View
                });
                return;
            } else {
                var apiToCall = Skilltron.model.Program.getProgramsMethodName(this.props.userContext),
                    isCorpLearner = Skilltron.model.User.isLearner(this.props.userContext);

                var getProgramsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                    userName: this.props.user.userName,
                    callback: function (responseText) {
                        var programsData = JSON.parse(responseText), programs = [];
                        programsData.forEach(function (programData) {
                            programs.push(new Skilltron.model.Program({
                                programId: programData.programId,
                                name: programData.name,
                                description: programData.description,
                                imageUrl: programData.imageUrl,
                                skillCount: programData.skillCount,
                                deliveryModel: programData.deliveryModel,
                                programCategoryName: programData.programCategoryName,
                                authorUserId: programData.authorUserId,
                                isAccessible: programData.isAccessible
                            }));
                        });

                        if (that.props.fromLogin === true) {
                            if (isCorpLearner || (programs.length === 1 && !that.props.user.canAddPrograms())) {
                                // Invoking the redirect display after 4s of animation - assumes AJAX call is complete by now
                                // setTimeout(function () {
                                var destinationProgramId = isCorpLearner ? 0 : programs[0].programId;
                                var landingUrl = that.props.user.getProgramLandingPageUrl(destinationProgramId, isCorpLearner);
                                Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
                                // }, that.props.fromLogin ? 4000 : 100);
                                return;
                            }
                        }

                        // Invoking the programs list display after 4s of animation - assumes AJAX call is complete by now
                        // setTimeout(function () {
                        that.setState({
                            loadingState: programs.length === 0 ?
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            programs: programs
                        });
                        // }, that.props.fromLogin ? 4000 : 100);
                    }
                });
                getProgramsOperation.submitRequest();
            }

        }
    },

    showFetchingMessage: function () {
        var msg = this.props.viewType === V.ProgramsViewTypes.PROGRAM_EDIT_VIEW ?
            S.getLocaleText("programsView.listing.fetchingInProgressForEdit") :
            S.getLocaleText("programsView.listing.fetchingInProgress");
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={msg}/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayType={S.getLocaleText("programsView.listing.emptyMessageTypeName")}
                                            displayAddBtn={this.canUserAddProgram()}
                                            onAdd={this.enterProgramAddition}/>
        );

    },

    selectProgramType: function (selectedProgram) {
        this.setState({
            programListingType: selectedProgram
        }, this.clearStateAndCall(this.getProgramsForCurrentSelection));
    },

    getDropdownValue: function (dropDownOptions) {
        var currentOption = this.state.programListingType;

        var optionInDropdown = dropDownOptions.find(function (option) {
            return option.value === currentOption.value
        });
        if (currentOption.count !== optionInDropdown.count) {
            return optionInDropdown;
        } else {
            return currentOption;
        }

    },


    showData: function () {
        var toRender;

        switch (this.props.viewType) {
            case V.ProgramsViewTypes.DEFAULT:
                if (Skilltron.model.User.isTeacher(this.props.userContext)) {
                    return (
                        <CorpProgramsView user={this.props.user}
                                             userContext={this.props.userContext}
                                             onProgramDeletion={this.onProgramDeletion}
                                             enterProgramAddition={this.enterProgramAddition}/>
                    );
                }
                var programs = [];
                var programsToDisplay = this.state.programs;

                programsToDisplay.forEach(function (programData, i) {
                    programs.push(
                        <SkilltronUI.view.programs.ProgramListing key={i + 1}
                                                                  user={this.props.user}
                                                                  editable={this.props.user.canAddPrograms()}
                                                                  programData={programData}
                                                                  onProgramDeletion={this.onProgramDeletion}
                                                                  userContext={this.props.userContext}
                                                                  listClassName="count-less-than-threshold"/>
                    );

                }, this);

                var addNewActionButtonCls = "floating-action-button",
                    isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();
                addNewActionButtonCls += (!this.canUserAddProgram() || isMobileDevice) ? " hide" : "";
                var eduView = (<div className={"program-panel-container position-relative " + this.props.ctrCls}>
                    <div className={"col-xs-12 panel-header text-uppercase hidden-xs "}>
                        <div className="panel-header-text">
                            {"Your {0}".format(S.getLocaleText("common.programs"))}
                        </div>
                    </div>
                    <ul className="program-list">
                        {programs}
                    </ul>
                    <AppButton buttonCls={addNewActionButtonCls} buttonIconCls="icon-add2"
                               clickHandler={this.enterProgramAddition}/>
                </div>);

                toRender = eduView;
                break;
            case V.ProgramsViewTypes.PROGRAM_ADDITION:
                toRender = this.showProgramCreationScreen();
                break;
            case V.ProgramsViewTypes.PROGRAM_EDIT_VIEW:
                toRender = this.showProgramCreationScreen();
                break;
        }

        return toRender;
    },


    onProgramDeletion: function (programToDelete) {
        var programs = this.state.programs;
        var deletedProgram = programs.findAndRemove(function (program) {
            return program.programId === programToDelete.programId;
        });
        if (deletedProgram) {
            this.setState({
                loadingState: programs.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                programs: programs
            });
        }
    },

    showProgramCreationScreen: function () {
        var programData;
        if (this.props.viewType === V.ProgramsViewTypes.PROGRAM_ADDITION) {
            programData = new Skilltron.model.Program();
            programData.setImageUrl(""); // User will need to select the image using a selector
        } else {
            programData = this.state.programInfo;
        }

        return <SkilltronUI.view.program.ProgramCreationHelper ctrCls={this.props.ctrCls}
                                                               userContext={this.props.userContext}
                                                               programData={programData} user={this.props.user}
                                                               onCreateOrSave={this.addProgramToList}/>;
    },

    canUserAddProgram: function () {
        var isUserInTrainerContext = (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER ||
            this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER);
        return isUserInTrainerContext && this.props.user.canAddPrograms();
    },

    enterProgramAddition: function () {
        Skilltron.app.AppHelper.navigateToUrl("/programs/add");
    },

    addProgramToList: function (savedProgram) {
        var url = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.navigateToUrl(url);
    }

});
