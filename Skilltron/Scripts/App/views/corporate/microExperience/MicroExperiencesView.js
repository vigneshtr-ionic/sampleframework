import React, {Component, PropTypes} from "react";
import {
    changeListType,
    setDefaultFilter,
    setFilterOptions,
    setRefreshScreen
} from "../../../redux/actions/searchAndFilter/SearchAndFilterActions";
import {connect} from "react-redux";
import withSearchAndFilter from "../../../components/hoc/searchAndFilter/withSearchAndFilter";
import TRAINER_LIST_SCREEN_TYPE from "../../../model/searchAndFilter/TrainerListScreenType";
import LIST_TYPE from "../../../model/searchAndFilter/ListType";
import {LoadingState} from "../../../model/enum/LoadingState";
import {
    addMicroExperiences,
    setRefreshMicroExperiences
} from "../../../redux/actions/microExperience/MicroExperienceActions";
import ORDER_TYPE from "../../../model/searchAndFilter/OrderType";
import SORT_TYPE from "../../../model/searchAndFilter/SortType";
import MicroExperienceListView from "./MicroExperienceListView";

class MicroExperiencesView extends Component {
    constructor(props) {
        super(props);
        this.initialLoading = true;
        if (props?.refreshMicroExperience !== false) {
            this.resetModuleData();
        } else {
            this.initialLoading = false;
        }
    }

    componentDidUpdate(prevProps, prevState, snapshot) {
        if (this.props.refreshMicroExperience !== false && prevProps.refreshMicroExperience !== this.props.refreshMicroExperience) {
            this.props.setRefreshScreen({
                user: this.props.user,
                refreshState: {
                    resetModules: false
                },
                includeFiltersInResponse: false
            });
        } else {
            if (!this.initialLoading || this.props.isSearchClear) {
                const isSortChanged = prevProps.sortBy?.value !== this.props.sortBy?.value;
                const isListTypeChanged = prevProps?.listType?.value !== this.props.listType?.value;
                const isSearchSubmit = this.props?.isSearchSubmit && prevProps?.isSearchSubmit !== this.props?.isSearchSubmit;
                const fetchingNewData = this.props.fetchingNewData && prevProps.fetchingNewData !== this.props.fetchingNewData
                if (isSortChanged || isListTypeChanged || fetchingNewData || isSearchSubmit || this.props.isSearchClear) {
                    this.getMicroExperiences(this.props.refreshMicroExperience !== false ? false : this.props.isSearchSubmit);
                }
            }
        }
        this.initialLoading = false;
    }

    resetModuleData = () => {
        this.initialLoading = false;
        const {defaultSortOptions, setDefaultFilter, user} = this.props;
        setDefaultFilter({
            user,
            defaultSortOptions,
            searchText: ''
        });
    }

    getMicroExperiences = (fromSearch = false) => {
        const apiUrl = this.getUrlWithParams("/trainers");
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: response => {
                const microExperienceResponse = JSON.parse(response);
                this.props.addMicroExperiences({
                    microExperienceResponse,
                    fromSearch
                }).then(() => {
                    this.props.setFilterOptions({user: this.props.user})
                })
            }
        }).submitRequest();
    }

    getUrlWithParams = (baseUrl) => {
        const {offset, limit, listType, sortBy, orderBy, searchText} = this.props;
        const offsetParams = `offset=${offset}`;
        const fetchCountParams = `fetchCount=${limit}`
        const createdByParams = `createdBy=${listType?.value || LIST_TYPE.ALL}`;
        const orderByParams = `orderBy=${sortBy ? sortBy?.value?.split("_")[0] : SORT_TYPE.RECENT}`;
        const orderByTypeParams = `orderByType=${orderBy || ORDER_TYPE.ASCENDING_ORDER}`;
        const searchTextParams = searchText?.trim() !== "" ? `searchText=${searchText}` : "";
        return `${baseUrl}?${offsetParams}&${fetchCountParams}&${createdByParams}&${orderByParams}&${orderByTypeParams}&${searchTextParams}`;
    }

    onCreateNewMicroExperience = () => {
        Skilltron.app.AppHelper.navigateToUrl("/t/microExperiences/typeSelection");
    }

    renderEmptyView = () => {
        return (
            <div className="corp-empty-view empty-modules-view">
                <div className="corp-empty-content">
                    <img className={"corp-empty-icon empty-skills-icon"}
                         src="Images/illustrations/micro-experience-empty.svg" alt=" "/>
                    <div
                        className="corp-not-created-msg skill-not-created-msg msg micro-experience-empty-msg">
                        {S.getLocaleText("microExperiences.emptyMessage")}
                    </div>
                    <div className="buttons-container">
                        <AppButton buttonCls="new-btn create-new corp-empty-add-new"
                                   clickHandler={this.onCreateNewMicroExperience}
                                   buttonLabel={S.getLocaleText("microExperiences.createNew")}/>
                    </div>
                </div>
            </div>
        );
    }

    render() {
        const {
            loadingState,
            user,
            userContext
        } = this.props;

        if (loadingState === LoadingState.FETCHED_BUT_EMPTY) {
            return this.renderEmptyView();
        }

        const headerHeight = 103;
        const isLoading = loadingState === LoadingState.FETCHING;
        return (
            <div className={"full-width full-height"}
                 style={{height: isLoading ? `calc(100% - ${headerHeight}px)` : '100%'}}>
                <MicroExperienceListView user={user} userContext={userContext}/>
            </div>
        )
    }
}

MicroExperiencesView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: React.PropTypes.number,
    breadCrumbRenderer: React.PropTypes.func
}

MicroExperiencesView.defaultProps = {
    breadCrumbRender: Utils.emptyFn,
}

const mapStateToProps = state => {
    return state.microExperience
}

const mapDispatchToProps = (dispatch, componentProps) => {
    const screen = TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES;
    return {
        setDefaultFilter: (data) => dispatch(setDefaultFilter(data, screen)),
        addMicroExperiences: (data) => dispatch(addMicroExperiences(data)),
        setRefreshMicroExperiences: (data) => dispatch(setRefreshMicroExperiences(data)),
        changeListType: data => dispatch(changeListType(data, screen)),
        setFilterOptions: data => dispatch(setFilterOptions(data, screen)),
        setRefreshScreen: data => dispatch(setRefreshScreen(data, screen)),
    }
}

export default connect(mapStateToProps, mapDispatchToProps)(withSearchAndFilter(MicroExperiencesView, TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES));
