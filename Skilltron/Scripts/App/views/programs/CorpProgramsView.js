import React, {Component, PropTypes} from "react";
import withSearchAndFilter from "../../components/hoc/searchAndFilter/withSearchAndFilter";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import {connect} from "react-redux";
import {
    addPrograms,
    resetAll,
    setRefreshProgram,
    toggleParsedPrograms
} from "../../redux/actions/program/ProgramActions";
import {
    changeListType,
    setDefaultFilter,
    changeListTypeAndIds,
    setFilterOptions,
    setRefreshScreen,
    toggleShowIframe,
    toggleShowBulkCreate,
} from "../../redux/actions/searchAndFilter/SearchAndFilterActions";
import {LoadingState} from "../../model/enum/LoadingState";
import ProgramListView from "./ProgramListView";
import ParsedProgramList from "./ParsedProgramList";
import LIST_TYPE from "../../model/searchAndFilter/ListType";
import ClassroomExternalPageView from "../corporate/classroom/ClassroomExternalPageView";
import ClassroomPostMessageType from "../../model/classroom/ClassroomPostMessageType";

class CorpProgramsView extends Component {
    constructor(props) {
        super(props);
        this.initialLoading = true;
        this.isToSetListType = true;
        if (props?.refreshProgram !== false || props.includeFiltersInResponse) {
            this.resetProgramData();
        }
    }

    componentDidMount() {
        const isBulkCreateAllowed = this.props.user.getPlatformModuleConfiguration().isBulkCreateAllowed();
        const isBeta = this.props.user.getPlatformModuleConfiguration().isBulkCreateFeatureBeta();
        this.props.toggleShowBulkCreate({isEnable: isBulkCreateAllowed, isBeta})
    }

    componentDidUpdate = (prevProps, prevState, snapshot) => {
        if (this.props.refreshProgram !== false && prevProps.refreshProgram !== this.props.refreshProgram) {
            this.props.setRefreshScreen({
                user: this.props.user,
                refreshState: {
                    resetProgram: false
                },
                includeFiltersInResponse: this.props.includeFiltersInResponse
            });
            this.setPreviousSelectedFilter();
        } else {
            if (!this.initialLoading || this.props.isSearchClear) {
                const isSortChanged = prevProps.sortBy?.value !== this.props.sortBy?.value;
                const isListTypeChanged = prevProps?.listType?.value !== this.props.listType?.value;
                const isSearchSubmit = this.props?.isSearchSubmit && prevProps?.isSearchSubmit !== this.props?.isSearchSubmit;
                const fetchingNewData = this.props?.fetchingNewData && prevProps?.fetchingNewData !== this.props?.fetchingNewData
                const isModuleSearchTriggered = this.props.programSearchText !== prevProps.programSearchText;
                if ((!this.isToSetListType || !this.props.isTrainerSearchView) && (isSortChanged || isListTypeChanged || fetchingNewData || isSearchSubmit || this.props.isSearchClear || isModuleSearchTriggered)) {
                    this.getPrograms(this.props?.refreshProgram !== false ? false : this.props?.isSearchSubmit || this.props.includeFiltersInResponse);
                }
            }
        }
        this.initialLoading = false;
    }

    setPreviousSelectedFilter() {
        if (this.isToSetListType && this.props.isTrainerSearchView) {
            const selectedFilters = this.props.selectedFilters || {};
            const {selectedProgramCategory, selectedReleventFilters} = selectedFilters;
            if (selectedFilters != {}) {
                let programIds = "";
                if (selectedProgramCategory) {
                    programIds = this.removeDuplicateIds(selectedProgramCategory?.programIds || "");
                }
                const listType = this.filterRelevantItem(selectedReleventFilters || []);
                this.props.changeListTypeAndIds({
                    programIds: programIds || "",
                    isFilterTriggered: true,
                    listType
                })
            }
            this.isToSetListType = false;
            this.props.updateSelectedFilter({selectedProgramCategory, selectedReleventFilters});
        }
    }

    removeDuplicateIds = (ids) => {
        const programIds = ids.split(",").reduce((acc, id) => (!acc.includes(id) && id != "") ? acc.concat(id) : acc, []).join(",");
        return programIds;
    }

    resetProgramData = () => {
        const {
            defaultSortOptions,
            setDefaultFilter,
            user,
            includeFiltersInResponse,
            programSearchText = ''
        } = this.props;
        setDefaultFilter({
            user,
            includeFiltersInResponse,
            defaultSortOptions,
            searchText: includeFiltersInResponse ? programSearchText : '',
            isSearchSubmit: !!programSearchText
        });
        this.initialLoading = false;
    }

    resetAll = (resetProps = {}) => {
        this.props.resetAll(resetProps).then(() => this.getPrograms(false))
    }

    getUrlWithParams = (baseUrl) => {
        let params = "?";
        params += "limit={0}".format(this.props.limit);
        params += "&offset={0}".format(this.props.offset);
        params += "&createdBy={0}".format(this.props.listType?.value || 'all');
        params += this.props?.sortBy ? "&sortBy={0}".format(this.props.sortBy?.value?.split("_")[0]) : "";
        params += "&order={0}".format(this.props?.orderBy || 'asc');
        params += "&searchText={0}".format(this.props.includeFiltersInResponse ? this.props.programSearchText : this.props.searchText);
        params += "&programIds={0}".format(this.props.programIds || []);
        params += "&includeFiltersInResponse={0}".format(this.props.includeFiltersInResponse);
        params += "&isFilterTriggered={0}".format(this.props.isFilterTriggered || false);
        return baseUrl + params;
    }

    getPrograms = (fromSearch = false) => {
        const apiToCall = this.getUrlWithParams("api/program/getProgramsForTrainer");
        const getProgramsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: responseText => {
                const response = JSON.parse(responseText)
                this.props.addPrograms({
                    programResponse: response,
                    fromSearch
                }).then(() => {
                    this.props.setFilterOptions({user: this.props.user})
                })
            }
        });
        getProgramsOperation.submitRequest();
    }

    selectProgramType = (selectedProgram, isFilterTriggered = false) => {
        this.props.changeListType({
            listType: selectedProgram,
            isFilterTriggered
        });
    }

    programCategorySelection = (selectedProgramCategory) => {
        let programIds = "";
        let selectedProgramIds = this.props.programIds || "";
        const selectedCategory = this.props.selectedFilters?.selectedProgramCategory?.category || [];
        if (selectedProgramCategory.length > 0 && this.props.programFacets.length > 0) {
            programIds = this.getProgramIdsByCategory(selectedProgramCategory);
        }
        if (selectedProgramCategory.length != selectedCategory?.length) {
            let uncheckedValue = this.getUncheckedValue(selectedCategory, selectedProgramCategory);
            const uncheckedIds = this.getProgramIdsByCategory(uncheckedValue);
            selectedProgramIds = this.removeUncheckedIds(uncheckedIds);
        }
        selectedProgramIds += (selectedProgramIds != "") ? `,${programIds}` : programIds;
        selectedProgramIds = this.removeDuplicateIds(selectedProgramIds);
        this.props.changeListTypeAndIds({
            programIds: selectedProgramIds,
            isFilterTriggered: true,
            listType: this.props.listType
        });

        this.props.updateSelectedFilter({
            selectedProgramCategory: {
                category: selectedProgramCategory,
                programIds: this.getProgramIdsByCategory(selectedProgramCategory)
            }
        });
    }

    removeUncheckedIds = (programIds = "") => {
        let selectedProgramIds = (this.props.programIds || "").split(',');
        programIds = programIds.split(",");
        selectedProgramIds = selectedProgramIds.filter(val => !programIds.includes(val)).join(",");
        return selectedProgramIds;
    }

    getUncheckedValue = (preSelectedValues, selectedValues) => {
        return preSelectedValues.filter(val => !selectedValues.includes(val))
    }

    getProgramIdsByCategory = (selectedProgramCategory) => {
        const programCategories = this.props.programFacets?.filter(program => selectedProgramCategory.contains(program.programCategoryId))
        const programId = programCategories?.map(function (item) {
            return item.programId
        });
        return programId?.join(',') || "";
    }

    viewAllClick = () => {
        this.props.changeListType({
            listType: {
                value: LIST_TYPE.ALL,
                label: S.getLocaleText("common.all")
            },
            searchText: ''
        })
    }

    filterRelevantItem = (selectedRelevantFilter) => {
        let programListingTypeValue = LIST_TYPE.OTHERS
        if (selectedRelevantFilter.length === 0 || selectedRelevantFilter.length === 2) {
            programListingTypeValue = LIST_TYPE.ALL
        } else if (selectedRelevantFilter[0].value === this.props.user.userId) {
            programListingTypeValue = LIST_TYPE.RELEVANT_TO_ME;
        }
        const programListingType = {
            value: programListingTypeValue,
            label: ""
        }
        this.props.updateSelectedFilter({selectedReleventFilters: selectedRelevantFilter});
        this.selectProgramType(programListingType, true);
        return programListingType;
    }

    downloadTemplate = (e) => {
        e.stopPropagation();
        const downloadUrl = "api/account/getProgramImportTemplate/{0}/{1}".format(this.props.user.dbPointer, this.props.user.userPreferredLanguage);
        this.props.toggleTemplateOptions({
            showTemplateOptions: false
        }).then(() => {
            const excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl(downloadUrl);
            window.open(excelTemplateUrl);
        })
    }

    importPrograms = () => {
        if (!this.props.localFileSelector) {
            const allowedFileTypes = ["xls", "xlsx"];
            const localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.props.toggleTemplateOptions({
                showTemplateOptions: false,
                localFileSelector: localFileSelector
            }).then(() => localFileSelector.openFileBrowser());
        } else {
            this.props.localFileSelector.openFileBrowser();
        }
    }

    onLocalFileSelected = () => {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        const importUrl = "api/program/parseProgramsToImport/{0}".format(this.props.user.userPreferredLanguage)
        const parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(importUrl),
            fileObj: this.props.localFileSelector.getFile(),
            callback: (parseResponse) => {
                Skilltron.app.AppHelper.hideLoadingMask();
                const result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                const parsedResult = JSON.parse(result);
                if (parsedResult.message !== "[]") {
                    const resultPrograms = JSON.parse(parsedResult);
                    resultPrograms.forEach(program => {
                        program.isCategoryNameFilled = !this.props.user.isLxpClient() || program.categoryName?.length > 0;
                    });
                    this.props.toggleParsedPrograms({
                        programsToImport: resultPrograms,
                        showParsedPrograms: true
                    });
                } else {
                    this.props.toggleParsedPrograms({
                        showParsedPrograms: false
                    }).then(() => Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")}))
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText);
                const errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                if(response.errorCode==="EMPTY_EXCEL"){
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
                    return
                }
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    }

    onCloseIframe = () => {
        this.props.toggleShowIframe({isOpen: false})
    }

    renderSearchResultFilter = () => {
        const {modules, user, userContext, programFacets} = this.props;
        return (
            <div className="search-filter-facets-container col-xs-3 full-height">
                <Scrollbars>
                    <SkilltronUI.view.explore.ResultsFilter
                        key={"search-results-filter-program"}
                        modules={modules}
                        user={user}
                        toIncludeRelavanceFilter={Skilltron.model.User.isTeacher(userContext)}
                        programFacets={programFacets}
                        onProgramCategorySelection={this.programCategorySelection}
                        onReleventFilterSelection={this.filterRelevantItem}
                        selectedFilters={this.props.selectedFilters}
                        isTrainerSearchView={this.props.isTrainerSearchView}/>
                </Scrollbars>
            </div>
        )
    }

    renderParsedProgramList = () => {
        const {userContext, toggleParsedPrograms, programsToImport} = this.props;
        return (
            <ParsedProgramList userContext={userContext}
                               resetAll={this.resetAll}
                               toggleParsedPrograms={toggleParsedPrograms}
                               programsToImport={programsToImport}/>
        )
    };

    renderClassroomExternalPageView = () => {
        const {user, userContext} = this.props;
        return (
            <ClassroomExternalPageView
                onCloseIframe={this.onCloseIframe}
                initialPostMessageType={ClassroomPostMessageType.BULK_CREATE}
                user={user}
                userContext={userContext}/>
        )
    };

    renderEmptyView = () => {
        const {
            showParsedPrograms,
            totalCount,
            user,
            renderCreateButton = Utils.emptyFn
        } = this.props;
        if (showParsedPrograms) {
            return this.renderParsedProgramList();
        }
        const canShowViewAll = totalCount > 0 && user.toIncludeOthersContent() > 0;
        const emptyMessage = user.canAddPrograms() ? S.getLocaleText("programsView.listing.emptyMessage.program")
            : S.getLocaleText("programsView.listing.emptyMessage.relevant");

        return (
            <div className="corp-empty-view empty-programs-view">
                <div className="corp-empty-content">
                    <AppIcon iconCls={"corp-empty-programs"}
                             ctrCls={"corp-empty-icon empty-programs-icon show-loading-placeholder"}/>
                    <div
                        className="corp-not-created-msg program-not-created-msg msg">{emptyMessage}</div>
                    <div className="buttons-container">
                        {renderCreateButton(this.importPrograms, this.downloadTemplate)}
                        {canShowViewAll && <AppButton buttonCls="new-btn create-new corp-empty-add-new view-all"
                                                      clickHandler={this.viewAllClick}
                                                      buttonLabel={S.getLocaleText("programsView.listing.viewAllProgramLabel")}/>}
                    </div>

                </div>
            </div>
        );
    }

    render() {
        const {
            user,
            userContext,
            onProgramDeletion,
            includeFiltersInResponse,
            showParsedPrograms,
            loadingState,
            openIframe
        } = this.props;

        if (loadingState === LoadingState.FETCHED_BUT_EMPTY) {
            return this.renderEmptyView();
        }

        const isLoading = loadingState === LoadingState.FETCHING;
        const headerHeight = 53;
        return (
            <div className={"full-width full-height"}
                 style={{height: isLoading ? `calc(100% - ${headerHeight}px)` : '100%'}}>
                {!showParsedPrograms && includeFiltersInResponse && this.renderSearchResultFilter()}
                {!showParsedPrograms &&
                    <ProgramListView
                        user={user}
                        onProgramDeletion={onProgramDeletion}
                        userContext={userContext}
                        includeFiltersInResponse={includeFiltersInResponse}/>}
                {showParsedPrograms && this.renderParsedProgramList()}
                {openIframe && this.renderClassroomExternalPageView()}
            </div>
        )
    }
}

CorpProgramsView.propTypes = {
    ctrCls: PropTypes.string,
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    onProgramDeletion: PropTypes.func,
    enterProgramAddition: PropTypes.func,
    breadCrumbRenderer: PropTypes.func,
    includeFiltersInResponse: PropTypes.bool,
    programSearchText: PropTypes.string,
    updateSelectedFilter: PropTypes.func,
    isTrainerSearchView: PropTypes.bool,
    selectedFilters: PropTypes.object
}

CorpProgramsView.defaultProps = {
    ctrCls: "",
    onProgramDeletion: Utils.emptyFn,
    breadCrumbRenderer: Utils.emptyFn,
    enterProgramAddition: Utils.emptyFn,
    includeFiltersInResponse: false,
    programSearchText: "",
    updateSelectedFilter: Utils.emptyFn,
    isTrainerSearchView: false,
    selectedFilters: {}
}

const mapStateToProps = state => {
    const programList = state.program?.programs?.map((program) => new Skilltron.model.Program(program));
    return {...state.program, programs: programList};
}

const mapDispatchToProps = (dispatch, componentProps) => {
    const screen = TRAINER_LIST_SCREEN_TYPE.PROGRAM;
    return {
        setDefaultFilter: (data) => dispatch(setDefaultFilter(data, screen)),
        addPrograms: (data) => dispatch(addPrograms(data)),
        resetAll: (data) => dispatch(resetAll(data)),
        toggleParsedPrograms: (data) => dispatch(toggleParsedPrograms(data, screen)),
        setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
        setFilterOptions: (data) => dispatch(setFilterOptions(data, screen)),
        changeListType: data => dispatch(changeListType(data, screen)),
        setRefreshScreen: data => dispatch(setRefreshScreen(data, screen)),
        changeListTypeAndIds: data => dispatch(changeListTypeAndIds(data, screen)),
        toggleShowIframe: (data) => dispatch(toggleShowIframe(data, screen)),
        toggleShowBulkCreate: (data) => dispatch(toggleShowBulkCreate(data, screen))
    }
}

export default connect(mapStateToProps, mapDispatchToProps)(withSearchAndFilter(CorpProgramsView, TRAINER_LIST_SCREEN_TYPE.PROGRAM));
