import React, {Component} from "react";
import {LoadingState} from "../../../model/enum/LoadingState";
import {connect} from "react-redux";
import {
    changeListType,
    changeSearchText,
    changeSort,
    resetSearch,
    setDefaultFilter,
    toggleSearchExpand,
    toggleSearchSubmit,
    toggleShowIframe,
    toggleShowBulkCreate
} from "../../../redux/actions/searchAndFilter/SearchAndFilterActions";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";
import {toggleTemplateOptions} from "../../../redux/actions/program/ProgramActions";
import TRAINER_LIST_SCREEN_TYPE from "../../../model/searchAndFilter/TrainerListScreenType";
import BetaTag from "../../BetaTag";

const withSearchAndFilter = (WrappedComponent, screen) => {
    class SearchAndFilter extends Component {
        constructor(props) {
            super(props);
            this.componentRef = null;
        }

        checkValidSearch = () => {
            const {searchText = '', searchedText = ''} = this.props;
            const isValidSearch = searchText !== searchedText;
            if (isValidSearch) {
                this.props.toggleSearchSubmit({isSearchSubmit: true})
            }
        }

        onSearchTextChange = (e) => {
            this.props.changeSearchText({
                searchText: e.target.value,
                isSearchExpanded: true
            });
        }

        onKeyDown = (e) => {
            this.props.toggleSearchExpand({
                isSearchExpanded: true
            })
            if (e.keyCode === 13) {
                this.checkValidSearch();
            }
        }

        setDefaultSortPreference = (sortValue) => {
            const currentUserPreference = this.props.user.localUserPreference;
            currentUserPreference.setTrainerSkillsSortBy(sortValue);
        }

        onChangeSortBy = (option) => {
            const {isSearchSubmit = false, searchText, changeSort} = this.props;
            const {value} = option;
            changeSort({
                sortBy: option,
                searchText: searchText,
                isSearchSubmit
            }).then(() => {
                this.setDefaultSortPreference(value);
            })
        }

        onChangeFilter = (selectedProgram) => {
            this.props.changeListType({listType: selectedProgram})
        }

        onClickResetSearch = () => {
            this.props.resetSearch();
        }

        getUploadAndDownloadOptions = (importCallback, downloadTemplateCallback) => {
            const downloadLabel = S.getLocaleText("programsView.listing.downloadTemplateLabel");
            const importLabel = "{0} {1}".format(S.getLocaleText("common.import"), S.getLocaleText("common.programs"));
            return (
                <ul className={"options-list list-group template-options"}>
                    <li key="1" className="option-item list-group-item" onClick={downloadTemplateCallback}>
                        <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/>
                        <span className="option-label">{downloadLabel} </span>
                    </li>
                    <li key="2" className="option-item list-group-item" onClick={importCallback}>
                        <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/>
                        <span className="option-label">{importLabel}</span>
                    </li>
                </ul>
            )
        }

        onClickTemplateOptions = () => {
            this.props.toggleTemplateOptions({
                showTemplateOptions: !this.props.showTemplateOptions
            })
        }

        closeTemplateOptions = () => {
            this.props.toggleTemplateOptions({
                showTemplateOptions: false
            })
        }

        openIframe = () => {
            this.props.toggleShowIframe({isOpen: true})
        }

        renderUploadAndDownloadOptions = (importCallback, downloadTemplateCallback) => {
            return (
                <div
                    className={"options-button-container corp-template-options-container Select {0}".format(this.props.showTemplateOptions ? 'is-open' : '')}
                    onClick={this.onClickTemplateOptions}
                    onBlur={this.closeTemplateOptions}
                    tabIndex={0}>
                    <div className={"Select-arrow-zone"}><span className={"Select-arrow"}/></div>
                    {this.props.showTemplateOptions && this.getUploadAndDownloadOptions(importCallback, downloadTemplateCallback)}
                </div>
            )
        }

        renderSearchInput = (isLoading) => {
            const {searchText, isSearchExpanded} = this.props;
            return (
                <SkilltronUI.util.ExpandingSearchBox
                    value={searchText}
                    isLoading={isLoading}
                    onChange={this.onSearchTextChange}
                    placeholder={ListWithFilterHelper.getSearchPlaceholderText(screen)}
                    onSearchSubmit={this.checkValidSearch}
                    isExpanded={isSearchExpanded}
                    onKeyDown={this.onKeyDown}
                />
            );
        }

        renderSortDropDown = (isLoading) => {
            const {sortBy, sortByOptions} = this.props;
            const newContainerClass = "sort-by-filter-move-left";
            return (
                <SelectControl className={`sort-by-filter trainer-dropdown ${newContainerClass}`}
                               placeholder={S.getLocaleText("trainerView.sortOptions.sortByLabel")}
                               value={sortBy}
                               options={sortByOptions}
                               onChange={this.onChangeSortBy}
                               clearable={false}
                               searchable={false}
                               aria-expanded={false}
                               disabled={isLoading}
                />
            )
        }

        renderFilterDropDown = (isLoading) => {
            const {listType, filterOptions} = this.props;
            const newContainerClass = "created-by-filter-move-left";
            return (
                <SelectControl className={`new-btn created-by-filter trainer-dropdown ${newContainerClass}`}
                               placeholder={S.getLocaleText("trainerView.sortOptions.sortByLabel")}
                               value={listType?.value}
                               options={filterOptions}
                               onChange={this.onChangeFilter}
                               clearable={false}
                               searchable={false}
                               aria-expanded={false}
                               disabled={filterOptions?.length === 1 || isLoading}
                />
            )
        }

        renderSearchResultsMessage = (style) => {
            const {searchCount, searchText, listTypeText, searchedText} = this.props;
            const resultText = S.getLocaleText(searchCount === 1 ? "common.result" : "common.results");
            return (
                <div className="search-results-message" style={style}>
                    <span className="bold-content">"{searchCount}"</span>
                    {` ${resultText} `}
                    {S.getLocaleText("common.foundForLbl")}
                    <span className="bold-content">{` "${searchedText || searchText}"`}</span>
                    {` ${S.getLocaleText("common.in")} `}
                    {listTypeText}
                    <span className={"clear-search"} onClick={this.onClickResetSearch}>
                        {S.getLocaleText("common.clear")}
                    </span>
                </div>
            );
        }

        renderBetaTag = () => {
            const {isBeta = false} = this.props;
            if (isBeta) {
                return <BetaTag tagCls={"bulk-create-beta-tag"}/>
            }
        }

        renderBulkCreateButton = () => {
            const {showBulkCreate = false} = this.props;
            if (showBulkCreate) {
                return (
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("classroom.tooltip")}
                        position={Skilltron.model.PositionTypes.BOTTOM}
                        ctrCls={"bulk-create-tooltip"}>
                        <AppButton
                            buttonRef={(node) => {
                                node?.style.setProperty("background-color", "white", "important")
                                node?.style.setProperty("padding-left", "14px", "important")
                            }}
                            buttonCls={"new-btn secondary-button trainer-bulk-create"}
                            clickHandler={this.openIframe}
                            buttonLabel={S.getLocaleText("classroom.bulkCreate")}
                            renderCustomTag={this.renderBetaTag}
                        />
                    </SkilltronUI.util.Tooltip>
                )
            }
        }

        renderCreateButton = (
            importCallback = this.componentRef?.importPrograms,
            downloadTemplateCallback = this.componentRef?.downloadTemplate
        ) => {
            const {user, isProgramEditable = false, isSkillEditable = false} = this.props;
            const isProgram = screen === TRAINER_LIST_SCREEN_TYPE.PROGRAM;
            const canCreate = ListWithFilterHelper.canCreate(screen, user, isProgramEditable, isSkillEditable);
            if (canCreate) {
                const callbackFunction = ListWithFilterHelper.creationCallback(screen, this.props);
                const buttonLabel = ListWithFilterHelper.createButtonText(screen)
                const createButton = <AppButton buttonCls={"new-btn create-new"}
                                                clickHandler={callbackFunction}
                                                buttonLabel={buttonLabel}/>
                if (isProgram) {
                    return (
                        <div className="input-group">
                            {createButton}
                            <div className="input-group-addon">
                                {this.renderUploadAndDownloadOptions(importCallback, downloadTemplateCallback)}
                            </div>
                        </div>
                    )
                }
                return createButton;
            }
        }

        render = () => {
            const {
                loadingState,
                breadCrumbRenderer = Utils.emptyFn,
                includeFiltersInResponse,
                ctrCls = "",
                searchedText,
                showParsedPrograms
            } = this.props;

            const horizontalPadding = 32;

            const style = {
                width: `calc(100% - ${horizontalPadding * 2}px)`,
                margin: `0 ${horizontalPadding}px`
            }
            const isLoading = loadingState === LoadingState.FETCHING;
            const isEmptyView = loadingState === LoadingState.FETCHED_BUT_EMPTY;
            return (
                <div
                    className={"corp-program-panel-container program-panel-container position-relative {0} {1}".format(ctrCls, includeFiltersInResponse ? "trainer-search-result-panel" : "")}>
                    <div className="panel-header-text" style={style}>
                        {breadCrumbRenderer()}
                    </div>
                    {!isEmptyView && !includeFiltersInResponse && (screen === TRAINER_LIST_SCREEN_TYPE.PROGRAM ? !showParsedPrograms : true) && screen !== TRAINER_LIST_SCREEN_TYPE.ARTEFACT &&
                        <div id="corp-panel-header"
                             className={"col-xs-12 corp-panel-header text-uppercase hidden-xs"}
                             style={style}>
                            {this.renderSearchInput(isLoading)} 
                            {this.renderSortDropDown(isLoading)} 
                            {this.renderFilterDropDown(isLoading)}
                            {this.componentRef?.renderModerateButton && this.componentRef.renderModerateButton()}
                            {this.renderBulkCreateButton()}
                            {this.renderCreateButton()}
                            {this.componentRef?.renderJourneyNavigateButton && this.componentRef.renderJourneyNavigateButton()}
                        </div>}
                    {!!searchedText && !isLoading && !includeFiltersInResponse && (screen === TRAINER_LIST_SCREEN_TYPE.PROGRAM ? !showParsedPrograms : true) && this.renderSearchResultsMessage(style)}
                    <WrappedComponent
                        ref={(component) => {
                            this.componentRef = component
                        }}
                        renderCreateButton={this.renderCreateButton}
                        {...this.props}/>
                </div>
            )
        }
    }

    const mapStateToProps = state => {
        return state[screen]
    }

    const mapDispatchToProps = (dispatch) => ({
        setDefaultFilter: (data) => dispatch(setDefaultFilter(data, screen)),
        changeSort: (data) => dispatch(changeSort(data, screen)),
        changeListType: (data) => dispatch(changeListType(data, screen)),
        resetSearch: (data) => dispatch(resetSearch(data, screen)),
        changeSearchText: (data) => dispatch(changeSearchText(data, screen)),
        toggleSearchExpand: (data) => dispatch(toggleSearchExpand(data, screen)),
        toggleSearchSubmit: (data) => dispatch(toggleSearchSubmit(data, screen)),
        toggleTemplateOptions: data => dispatch(toggleTemplateOptions(data, screen)),
        toggleShowIframe: (data) => dispatch(toggleShowIframe(data, screen)),
        toggleShowBulkCreate: (data) => dispatch(toggleShowBulkCreate(data, screen))
    })

    return connect(mapStateToProps, mapDispatchToProps)(SearchAndFilter);
}

export default withSearchAndFilter;

