import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.program");

const ProgramCreationHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        userContext: React.PropTypes.number,
        programData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        onCreateOrSave: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCreateOrSave: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            programData: this.props.programData,
            allProgramCategories: [],
            programsToImport: false,
            showParsedPrograms: false,
            textForRecommendations: this.props.programData.name,
            programImageId: null,
        };
    },

    componentDidMount: function () {
        var me = this;
        var isTrainerSkillsViewV2Enabled = this.props.user.isTrainerSkillsViewV2Enabled();
        var getAllCategoryIds = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getAvailableProgramCategories"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allProgramCategories = JSON.parse(data);
                if (allProgramCategories.length > 0) {
                    me.setState({
                        allProgramCategories: isTrainerSkillsViewV2Enabled ? allProgramCategories.filter(programCategory => !programCategory.isSystemGenerated) : allProgramCategories
                    }, function () {
                        if (!isTrainerSkillsViewV2Enabled) {
                            me.setDefaultProgramCategoryId();
                        }
                    });
                }
            }
        });
        getAllCategoryIds.submitRequest(); // Update new categories to state.allProgramCategories
    },

    renderParsedProgramList: function () {
        var columns = [
            {
                key: "programName",
                name: S.getLocaleText("programsView.parsedProgramList.programName"),
                cls: "col-sm-4 col-xs-12 break-long-text heading",
            },
            {
                key: "categoryName",
                name: S.getLocaleText("programsView.parsedProgramList.categoryName"),
                cls: "col-sm-3 col-xs-12 break-long-text heading",
            },
            {
                key: "skillName",
                name: S.getLocaleText("programsView.parsedProgramList.skillName"),
                cls: "col-sm-4 col-xs-12 break-long-text heading",
            }];
        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              ctrCls={"v-span-viewport-below-top-bar gr-full-width col-xs-12 col-lg-10 col-lg-offset-1 "}
                                              rowsData={this.state.programsToImport}
                                              identifierColumn={"rowId"}
                                              searchable={false}
                                              needHorizontalScroll={false}
                                              title={S.getLocaleText("programsView.creation.importHeading")}
                                              proceedButtonLabel={S.getLocaleText("programsView.creation.importButtonLabel")}
                                              onProcessSelection={this.createSelectedPrograms}
                                              onCancel={this.backToCreation}
                                              columns={columns}/>
    },

    createSelectedPrograms: function (selectedPrograms) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("programsView.creation.importInProgress")
        });
        var selectedProgramsList = selectedPrograms.map(function (program) {
            return program.data;
        });
        var me = this;
        var importSkillOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/importProgramsSkills"),
            parameterString: JSON.stringify({
                programImports: selectedProgramsList,
                userContext: this.props.userContext
            }),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.backToCreation();
            }
        });
        importSkillOperation.submitRequest();
    },

    backToCreation: function () {
        this.props.onCreateOrSave();
    },

    render: function () {

        if (this.state.showParsedPrograms) {
            return this.renderParsedProgramList();
        }

        var ctrCls = this.props.ctrCls +
            " data-input-form programs-details-input-form";
        var centerAlignCls = "col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6";
        var canCreate = this.state.programData.isNameValid() && this.state.programData.imageUrl.length > 0 && !this.state.programData.imageUrl.startsWith("http");
        var categoryList = this.renderCategoryList();

        return (
            <div className={"app-form-container"}>
                <div className={ctrCls}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}/>
                    <div
                        className={"text-center form-heading top-heading {0}".format(centerAlignCls)}>{S.getLocaleText("programsView.creation.heading")}</div>
                    <div className={"program-creation-form"}>
                        <Scrollbars>
                            <div className={centerAlignCls}>
                                <div
                                    className={"required-field {0}".format(categoryList ? 'half-width' : 'full-width')}>
                                    <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                        placeholder={S.getLocaleText("programsView.creation.programNameFieldPlaceHolder")}
                                                                        ctrCls="input-item" onChange={this.onNameChange}
                                                                        labelItem={S.getLocaleText("programsView.creation.programNameField")}
                                                                        onBlur={this.getRecommendedImages}
                                                                        isRequired={true}
                                                                        value={this.state.programData.name}
                                                                        focused={true}/>
                                </div>
                                {categoryList}
                                <div className="input-item">
                                    <div className="input-label-item">
                                        {S.getLocaleText("programsView.creation.programDescriptionField")}
                                    </div>
                                    <SkilltronUI.util.ExpandingTextArea rows="3"
                                                                        placeholder={S.getLocaleText("programsView.creation.programDescriptionFieldPlaceHolder")}
                                                                        ctrCls="input-item description"
                                                                        onChange={this.onDescriptionChange}
                                                                        isRequired={false}
                                                                        value={this.state.programData.description}/>
                                </div>
                                <SkilltronUI.util.RequiredField ctrCls="input-item"
                                                                labelItem={S.getLocaleText("programsView.creation.programImageField")}>
                                    <SkilltronUI.util.ImageSelectorAndCropper
                                        defaultImageUrl={this.state.programData.imageUrl}
                                        label={S.getLocaleText("programsView.creation.programImageFieldPlaceHolder")}
                                        allowedAspectRatio={1} onReady={this.setProgramImage}
                                        includeRecommendations={true}
                                        defaultImages={Skilltron.model.CorpStockImages.Programs}
                                        textForRecommendations={this.state.textForRecommendations}
                                        autoCropArea={1} onSelectionCancelled={this.removeProgramImage}
                                        onImageError={this.removeProgramImage}/>
                                </SkilltronUI.util.RequiredField>
                            </div>
                        </Scrollbars>
                    </div>
                </div>
                <div className="button-container program-creation text-center">
                    <SkilltronUI.util.BackNavigationControl ctrCls={"secondary-button"}
                                                            displayLabel={"common.cancelButton"}
                                                            displayType={Skilltron.model.BackNavDisplayType.BUTTON}/>
                    <AppButton
                        buttonLabel={this.props.programData.isNew() ? "common.createButton" : "common.saveButton"}
                        buttonCls="action text-uppercase"
                        buttonIconCls={this.props.programData.isNew() ? "icon-add" : "icon-save"}
                        clickHandler={this.saveProgram} disabled={!canCreate}/>
                </div>
                <SkilltronUI.util.ResumableJS
                    ref={"programCreationImageUpload"}
                    onUploadComplete={this.proceedToSaveProgram}
                    contextType={Skilltron.model.FileProcessing.FileContextTypes.PROGRAM_CREATION}></SkilltronUI.util.ResumableJS>
            </div>
        );
    },


    promptForProgramImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        const importUrl = "api/program/parseProgramsToImport/{0}".format(me.props.user.userPreferredLanguage);
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(importUrl),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult.message !== "[]") {
                    var resultPrograms = JSON.parse(parsedResult);
                    me.setState({
                        programsToImport: resultPrograms,
                        showParsedPrograms: true
                    });
                } else {
                    me.setState({
                        showParsedPrograms: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")});
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    renderCategoryList: function () {

        if (!this.state.allProgramCategories?.length) {
            return;
        }

        const selectedProgramCategory = this.state.allProgramCategories
            ?.find(category => category.categoryId === this.state.programData.programCategoryId);

        let renderCategoryDropdown = null;
        const isLxpClient = this.props.user.isLxpClient();
        if(isLxpClient && selectedProgramCategory && this.state.allProgramCategories?.length === 1 && !this.props.user.isTrainerSkillsViewV2Enabled()) {
            renderCategoryDropdown = (
                <div className="program-category-label">
                    {selectedProgramCategory.categoryName || "-"}
                </div>
            );
        } else {
            const programCategoryOptions = this.state.allProgramCategories
                ?.map(({ categoryName, categoryId })  => ({label: categoryName, value: categoryId}));
            renderCategoryDropdown = (
                <SelectControl
                    key={new Date().valueOf()}
                    value={this.state.programData.programCategoryId}
                    ctrCls="col-xs-12 type-selector"
                    clearable={false}
                    placeholder={S.getLocaleText("common.selectLabel")}
                    searchable={true}
                    onChange={this.updateCategoryToProgramObject}
                    options={programCategoryOptions}
                />
            );
        }

        return (
            <div className={"input-item half-width "}>
                <div
                    className="input-label-item"
                >
                    { S.getLocaleText("programsView.creation.programCategoryFieldName") }
                </div>
                { renderCategoryDropdown }
            </div>
        );
    },

    setDefaultProgramCategoryId: function () {
        // if Not-LXP instance OR if programCategoryId is already set for the program, do nothing
        if(!this.props.user.isLxpClient() || !!this.state.programData.programCategoryId) {
            return;
        }

        // For LXP instance, if programCategoryId not already set on the program, set the first client-created category as the program category for it
        const firstClientCreatedCategory = this.state.allProgramCategories?.find(cat => !cat.isSystemGenerated);
        const firstSystemCreatedCategory = this.state.allProgramCategories?.find(cat => cat.isSystemGenerated);

        if(firstClientCreatedCategory) {
            this.updateCategoryToProgramObject({ label: firstClientCreatedCategory.categoryName, value: firstClientCreatedCategory.categoryId });
        } else if(firstSystemCreatedCategory) {
            this.updateCategoryToProgramObject({ label: firstSystemCreatedCategory.categoryName, value: firstSystemCreatedCategory.categoryId });
        }
    },

    updateCategoryToProgramObject: function (category) {
        var programData = this.state.programData;
        programData.setProgramCategoryID(category.value);
        this.setState({
            programData: programData
        });
    },

    onNameChange: function (newText) {
        var programData = this.state.programData;
        programData.setName(newText?.trim());
        this.setState({
            programData: programData
        });
    },

    onDescriptionChange: function (newText) {
        var programData = this.state.programData;
        programData.setDescription(newText);
        this.setState({
            programData: programData
        });
    },

    setProgramImage: function (programImageDataUrl, programImageId = null) {
        var programData = this.state.programData;
        programData.setImageUrl(programImageDataUrl);
        this.setState({
            programData: programData,
            programImageId: programImageId
        });
    },

    removeProgramImage: function () {
        this.setProgramImage("");
    },
    proceedToSaveProgram: function (uploadedResult) {
        var me = this;
        me.props.setRefreshProgram({refreshProgram: true});
        var programToSave = Utils.extend({}, this.state.programData);
        programToSave.imageUrl = uploadedResult.url;
        var saveProgramOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/saveProgram"),
            parameterString: JSON.stringify(programToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var programId = JSON.parse(data);
                if (me.state.programData.isNew()) {
                    me.state.programData.setProgramId(programId);
                }
                me.props.onCreateOrSave(me.state.programData);
            }
        });
        saveProgramOperation.submitRequest();
        this.state.programImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.programImageId);
    },
    saveProgram: function () {
        var msg = this.props.programData.isNew() ? S.getLocaleText("programsView.creation.creationInProgress") :
            S.getLocaleText("programsView.creation.updateInProgress");
        Skilltron.app.AppHelper.showLoadingMask({text: msg});
        var imageFile = Skilltron.app.SimpleFileHelper.convertDataURLToFile(this.state.programData.imageUrl);
        this.refs.programCreationImageUpload.addFile(imageFile);
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.programData.name
        })
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data))
})

SkilltronUI.view.program.ProgramCreationHelper = connect(null, mapDispatchToProps)(ProgramCreationHelper);
