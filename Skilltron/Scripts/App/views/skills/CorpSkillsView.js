import React, {Component, PropTypes} from "react";
import withSearchAndFilter from "../../components/hoc/searchAndFilter/withSearchAndFilter";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import {connect} from "react-redux";
import {
    changeListType,
    setDefaultFilter,
    setFilterOptions, setRefreshScreen,
    changeListTypeAndIds
} from "../../redux/actions/searchAndFilter/SearchAndFilterActions";
import {LoadingState} from "../../model/enum/LoadingState";
import LIST_TYPE from "../../model/searchAndFilter/ListType";
import {
    addSkills,
    resetSkills,
    setRefreshSkill,
    toggleDeleteConfirmation
} from "../../redux/actions/skill/SkillActions";
import SkillListView from "./SkillListView";
import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import SORT_TYPE from "../../model/searchAndFilter/SortType";

class CorpSkillsView extends Component {
    constructor(props) {
        super(props);
        this.initialLoading = true;
        this.isToSetListType = true;
        if (props?.refreshSkill !== false || props?.includeFiltersInResponse) {
            this.resetSkillData();
        }
    }

    componentDidUpdate(prevProps, prevState, snapshot) {
        if (this.props.refreshSkill !== false && prevProps.refreshSkill !== this.props.refreshSkill) {
            this.props.setRefreshScreen({
                user: this.props.user,
                refreshState: {
                    refreshSkill: false
                },
                includeFiltersInResponse: this.props.includeFiltersInResponse
            });
            this.setPreviousSelectedFilter();
        } else {
            if (!this.initialLoading || this.props.isSearchClear) {
                const isSortChanged = prevProps.sortBy?.value !== this.props.sortBy?.value;
                const isListTypeChanged = prevProps?.listType?.value !== this.props.listType?.value;
                const isSearchSubmit = this.props?.isSearchSubmit && prevProps?.isSearchSubmit !== this.props?.isSearchSubmit;
                const fetchingNewData = this.props.fetchingNewData && prevProps.fetchingNewData !== this.props.fetchingNewData
                const isModuleSearchTriggered = this.props.skillSearchText !== prevProps.skillSearchText;
                if ((!this.isToSetListType || !this.props.isTrainerSearchView) && (isSortChanged || isListTypeChanged || fetchingNewData || isSearchSubmit || this.props.isSearchClear || isModuleSearchTriggered)) {
                    this.getSkills(this.props.refreshSkill !== false ? false : this.props.isSearchSubmit || this.props.includeFiltersInResponse);
                }
            }
        }
        this.initialLoading = false;
    }

    setPreviousSelectedFilter () {
        if (this.isToSetListType && this.props.isTrainerSearchView) {
            const selectedFilters = this.props.selectedFilters || {};
            const { selectedProgramCategory, selectedReleventFilters, selectedProgramIds } = selectedFilters;
            if (selectedFilters != {}) {
                let programIds = "";
                if (selectedProgramCategory || selectedProgramIds) {
                    programIds = this.removeDuplicateAndConcatProgramIds(selectedProgramIds, selectedProgramCategory)
                }
                const listType = this.filterRelevantItem(selectedReleventFilters || []);
                this.props.changeListTypeAndIds({
                    programIds: programIds || "",
                    isFilterTriggered: false,
                    listType
                })
            }
            this.isToSetListType = false;
            this.props.updateSelectedFilter({ selectedProgramCategory, selectedProgramIds, selectedReleventFilters });
        }
    }

    removeDuplicateAndConcatProgramIds = (selectedProgramIds, selectedProgramCategory) => {
        let programIds = selectedProgramIds || "";
        const programIdsByCategory = selectedProgramCategory?.programIds || "";
        programIds += (programIdsByCategory != "") ? `,${programIdsByCategory}` : "";
        programIds = this.removeDuplicateIds(programIds);
        return programIds;
    }

    removeDuplicateIds = (ids) => {
        const programIds= ids.split(",").reduce((acc, id) => (!acc.includes(id) && id != "") ? acc.concat(id) : acc, []).join(",");
        return programIds;
    }

    resetSkillData = () => {
        const {defaultSortOptions, setDefaultFilter, user, includeFiltersInResponse, skillSearchText = ''} = this.props;
        setDefaultFilter({
            user,
            includeFiltersInResponse,
            defaultSortOptions,
            searchText: includeFiltersInResponse ? skillSearchText : '',
            isSearchSubmit: !!skillSearchText
        });
        this.initialLoading = false;
    }

    resetAll = (resetProps = {}) => {
        this.props.resetSkills(resetProps).then(() => this.getSkills(false))
    }

    getUrlWithParams = (baseUrl) => {
        var sortBy = "";
        if(this.props.isTrainerSearchView)
        {
            sortBy = "&sortBy={0}".format(SORT_TYPE.RELEVANCE);
        }else{
            sortBy = this.props.sortBy ? "&sortBy={0}".format(this.props.sortBy?.value?.split("_")[0]) : "";
        }
        var params = "";
        params += "limit={0}".format(this.props.limit);
        params += "&offset={0}".format(this.props.skills.length);
        params += "&createdBy={0}".format(this.props.listType?.value || 'all');
        params += sortBy;
        params += "&order={0}".format(this.props?.orderBy || 'asc');
        params += "&searchText={0}".format(this.props.includeFiltersInResponse ? this.props.skillSearchText : this.props.searchText);
        params += "&programIds={0}".format(this.props.programIds || []);
        params += "&includeFiltersInResponse={0}".format(this.props?.includeFiltersInResponse);
        params += "&isFilterTriggered={0}".format(this.props?.isFilterTriggered || false);
        return baseUrl + params;
    }

    getSkills = (fromSearch = false) => {
        const {includeFiltersInResponse, programId, user} = this.props;
        const apiUrl = this.getUrlWithParams("api/skill/getSkillsForTrainer?programId={0}&".format(includeFiltersInResponse ? 0 : programId));
        const getSkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response) => {
                const skillResponse = JSON.parse(response);
                this.props.addSkills({
                    skillResponse,
                    fromSearch
                }).then(() => {
                    this.props.setFilterOptions({user: user})
                });
            }
        });
        getSkillsOperation.submitRequest();
    }

    deleteSkill = (event) => {
        event.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask();
        const deleteSkillOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/deleteSkill/{0}".format(this.props.skillToDelete)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: responseText => {
                this.props.toggleDeleteConfirmation({
                    showDeleteConfirmation: false,
                    skillToDelete: null
                }).then(() => {
                    this.props.resetSkills();
                    this.props.setRefreshProgram({
                        refreshProgram: true
                    });
                    var trainerSearchResultViewMode = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE));
                    if (trainerSearchResultViewMode === 3) {
                        this.props.onSkillDelete();
                    }
                })
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        deleteSkillOperation.submitRequest();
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

    selectSkillType = (selectedProgram, isFilterTriggered = false) => {
        this.props.changeListType({
            listType: selectedProgram,
            isFilterTriggered
        });
    }

    programSelection = (selectedProgram) => {
        let programIds = "";
        let selectedProgramIds = this.props.programIds || "";
        const selectedIds = this.props.selectedFilters?.selectedProgramIds?.split(',') || [];
        if (selectedProgram.length > 0) {
            programIds = selectedProgram.join(',');
        }
        if (selectedIds.length != selectedProgram?.length) {
            const uncheckedIds = this.getUncheckedValue(selectedIds, selectedProgram);
            selectedProgramIds = this.removeUncheckedIds(uncheckedIds?.join(","));
        }
        selectedProgramIds += selectedProgramIds != "" ? `,${programIds}` : programIds;
        selectedProgramIds = this.removeDuplicateIds(selectedProgramIds);
        this.props.changeListTypeAndIds({
            programIds: selectedProgramIds,
            isFilterTriggered: true,
            listType: this.props.listType
        });
        this.props.updateSelectedFilter({ selectedProgramIds: programIds });
    }

    programCategorySelection = (selectedProgramCategory) => {
        let programIds = "";
        let selectedProgramIds = this.props.programIds || "";
        const selectedCategory = this.props.selectedFilters?.selectedProgramCategory?.category || [];
        if (selectedProgramCategory.length > 0 && this.props.skillFacets.length > 0) {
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
        const programCategories = this.props.skillFacets?.filter(program => selectedProgramCategory.contains(program.programCategoryId))
        const programId = programCategories?.map(function (item) {
            return item.programId
        });
        return programId?.join(',') || "";
    }

    filterRelevantItem = (selectedRelevantFilter) => {
        let skillListingTypeValue = LIST_TYPE.OTHERS
        if (selectedRelevantFilter.length === 0 || selectedRelevantFilter.length === 2) {
            skillListingTypeValue = LIST_TYPE.ALL
        } else if (selectedRelevantFilter[0].value === this.props.user.userId) {
            skillListingTypeValue = LIST_TYPE.RELEVANT_TO_ME;
        }
        const skillListingType = {
            value: skillListingTypeValue,
            label: ""
        }
        this.props.updateSelectedFilter({ selectedReleventFilters: selectedRelevantFilter });
        this.selectSkillType(skillListingType, true);
        return skillListingType;
    }

    showDeleteConfirmationPopup = (skillId) => {
        this.props.toggleDeleteConfirmation({
            showDeleteConfirmation: true,
            skillToDelete: skillId
        })
    }

    hideDeleteConfirmation = (event) => {
        event.nativeEvent.stopImmediatePropagation();
        event.preventDefault();
        event.stopPropagation();
        this.props.toggleDeleteConfirmation({
            showDeleteConfirmation: false,
            skillToDelete: null
        })
    }

    preventClick = (event) => {
        event.preventDefault();
        event.stopPropagation();
    }

    openJourneyListing = () => {
        Skilltron.app.AppHelper.navigateToUrl("/journey/yourJourney");
    }

    renderJourneyNavigateButton = () => {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            return (
                <AppButton buttonCls="learner-journey" buttonIconCls="icon-analytics"
                           buttonLabel={S.getLocaleText("skillsView.listing.myJourneysButton")}
                           clickHandler={this.openJourneyListing}/>
            )
        }
    }

    renderSearchResultFilter = () => {
        const {modules, user, skillFacets, userContext} = this.props;
        return (
            <div className="search-filter-facets-container col-xs-3 full-height">
                <Scrollbars>
                    <SkilltronUI.view.explore.ResultsFilter key={"search-results-filter-skill"}
                                                            modules={modules} user={user}
                                                            skillFacets={skillFacets}
                                                            toIncludeRelavanceFilter={Skilltron.model.User.isTeacher(userContext)}
                                                            onProgramOnlySelection={this.programSelection}
                                                            onProgramCategorySelection={this.programCategorySelection}
                                                            onReleventFilterSelection={this.filterRelevantItem}
                                                            selectedFilters={this.props.selectedFilters}
                                                            isTrainerSearchView={this.props.isTrainerSearchView}/>
                </Scrollbars>
            </div>
        )
    }

    renderDeleteConfirmationModal = () => {
        return (
            <div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"new-delete-box delete-confirm-box"}
                        displayNoButton={true}
                        yesButtonText={S.getLocaleText("common.delete")}
                        noButtonText={S.getLocaleText("common.cancelButton")}
                        onSubmit={this.deleteSkill}
                        onCancel={this.hideDeleteConfirmation}
                        messageText={S.getLocaleText("skillsView.listing.wanttoDeleteSkill")}/>
                </SkilltronUI.util.LocalizedOverlay>
            </div>
        )
    }

    renderEmptyView = () => {
        const {
            user,
            totalCount,
            renderCreateButton = Utils.emptyFn,
            isProgramEditable,
        } = this.props;
        const canViewAllSkills = totalCount > 0 && user.toIncludeOthersContent();
        const canCreateSkill = isProgramEditable && user.canAddSubjects();
        const emptyMessage = canCreateSkill ? S.getLocaleText("skillsView.listing.emptyMessage.skill")
            : S.getLocaleText("skillsView.listing.emptyMessage.relevant");
        return (
            <div className="corp-empty-view empty-skills-view">
                <div className="corp-empty-content">
                    <img className={"corp-empty-icon empty-skills-icon"}
                         src="Images/illustrations/corp-empty-skills.png" alt=" "/>
                    <div className="corp-not-created-msg skill-not-created-msg msg">{emptyMessage}</div>
                    <div className="buttons-container" style={{justifyContent: 'center'}}>
                        {renderCreateButton()}
                        {canViewAllSkills ? <AppButton buttonCls="new-btn create-new corp-empty-add-new view-all"
                                                       clickHandler={this.viewAllClick}
                                                       buttonLabel={S.getLocaleText("skillsView.listing.viewAllSkill")}/> : ""}
                    </div>
                </div>
            </div>
        );
    }

    render() {
        const {
            user,
            userContext,
            includeFiltersInResponse,
            loadingState,
            showDeleteConfirmation,
            programId
        } = this.props;

        if (loadingState === LoadingState.FETCHED_BUT_EMPTY) {
            return this.renderEmptyView();
        }
        const headerHeight = 103;
        const isLoading = loadingState === LoadingState.FETCHING;
        return (
            <div className={"full-width full-height"}
                 style={{height: isLoading ? `calc(100% - ${headerHeight}px)` : '100%'}}>
                {includeFiltersInResponse && this.renderSearchResultFilter()}
                <SkillListView
                    programId={programId}
                    showDeleteConfirmationPopup={this.showDeleteConfirmationPopup}
                    user={user}
                    onSkillDeletion={this.resetAll}
                    userContext={userContext}
                    includeFiltersInResponse={includeFiltersInResponse}/>
                {showDeleteConfirmation && this.renderDeleteConfirmationModal()}
            </div>
        )
    }
}

CorpSkillsView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    programId: PropTypes.number,
    programName: PropTypes.string,
    enterSkillAddition: PropTypes.func,
    breadCrumbRenderer: PropTypes.func,
    isProgramEditable: PropTypes.bool,
    includeFiltersInResponse: PropTypes.bool,
    skillSearchText: PropTypes.string,
    onSkillDelete: PropTypes.func,
    updateSelectedFilter: PropTypes.func,
    isTrainerSearchView: PropTypes.bool,
    selectedFilters: PropTypes.object
}

CorpSkillsView.defaultProps = {
    ctrCls: "",
    programName: "",
    enterSkillAddition: Utils.emptyFn,
    breadCrumbRenderer: Utils.emptyFn,
    isProgramEditable: false,
    includeFiltersInResponse: false,
    skillSearchText: "",
    onSkillDelete: Utils.emptyFn,
    updateSelectedFilter: Utils.emptyFn,
    isTrainerSearchView: false,
    selectedFilters: {}
}

const mapStateToProps = state => {
    const skills = state.skill?.skills?.map((skill) => new Skilltron.model.Skill(skill));
    return {...state.skill, skills};
}

const mapDispatchToProps = (dispatch, componentProps) => {
    const screen = TRAINER_LIST_SCREEN_TYPE.SKILL;
    return {
        setDefaultFilter: (data) => dispatch(setDefaultFilter(data, screen)),
        addSkills: (data) => dispatch(addSkills(data)),
        resetSkills: (data) => dispatch(resetSkills(data)),
        setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
        toggleDeleteConfirmation: (data) => dispatch(toggleDeleteConfirmation(data)),
        changeListType: data => dispatch(changeListType(data, screen)),
        setFilterOptions: data => dispatch(setFilterOptions(data, screen)),
        setRefreshScreen: data => dispatch(setRefreshScreen(data, screen)),
        setRefreshProgram: data => dispatch(setRefreshProgram(data)),
        changeListTypeAndIds: data => dispatch(changeListTypeAndIds(data, screen))
    }
}

export default connect(mapStateToProps, mapDispatchToProps)(withSearchAndFilter(CorpSkillsView, TRAINER_LIST_SCREEN_TYPE.SKILL));
