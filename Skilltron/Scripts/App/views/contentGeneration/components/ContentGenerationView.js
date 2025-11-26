import React, { Component } from 'react';
import PropTypes from 'prop-types';
import DisprzSearchBar from '../../../components/disprz-components/SearchBar/DisprzSearchBar'
import { ReelFormatTypeConstants, ReelProgressStatusConstants } from '../helper/constants';
import { getProgressStatusClass } from '../helper/getProgressStatusClass';
import LIST_TYPE from '../../../model/searchAndFilter/ListType';

const { FETCHED_AND_AVAILABLE, FETCHED_BUT_EMPTY, FETCHING } = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates;
const MODULAR_API_URL = Skilltron.app.AppHelper.getModularMonolithApiUrl("");
const easyGeneratorUrl = "https://live.easygenerator.com/#/courses/"

class ContentGenerationView extends Component {
    static propTypes = {
        user: PropTypes.object.isRequired,
        breadCrumbRenderer: React.PropTypes.func
    };

    constructor(props) {
        super(props);
        this.state = {
            contents: [],
            continuationToken: null,
            loadingState: FETCHING,
            exception: '',
            fetchCount: 100,
            estimatedDuration: {},
            numberOfVideo: {},
            numberOfCourse: {},
            progressStatus: {},
            lastConvertedModuleUrl: {},
            searchText: '',
            listingTypeToDisplay: {}
        };
    }

    componentDidMount() {
        this.setState({
            listingTypeToDisplay: this.getListingTypes()[0]
        });
    }

    componentDidUpdate(prevProps, prevState) {
        if (prevState.listingTypeToDisplay?.value !== this.state.listingTypeToDisplay?.value) {
            this.fetchGeneratedContent();
        }
    }

    getListingTypes = () => {
        let defaultListingTypes = [
        {
            value: LIST_TYPE.ONLY_ME,
            label: `${S.getLocaleText("trainerView.sortOptions.createdByMe")}`,
            disabled: false
        }];
        const productPermissions = Skilltron.model.User.ProductPermissions;
        if(this.props.user.productPermissions.contains(productPermissions.VIEW_EDIT_AI_CONTENT_CREATED_BY_OTHERS)) {
            defaultListingTypes.push({
                value: LIST_TYPE.ALL,
                label: `${S.getLocaleText("common.all")}`,
                disabled: false
            });
        }
        return defaultListingTypes;
    }

    fetchGeneratedContent = () => {
        const createdBy = this.state.listingTypeToDisplay?.value ?? LIST_TYPE.ONLY_ME;
        new Heuristix.AjaxCaller({
            serviceUrl: `${MODULAR_API_URL}api/contents?trainerId={0}&fetchCount={1}&createdBy={2}`.format(this.props.user.userId, this.state.fetchCount, createdBy),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: 'access-token', value: Skilltron.app.StaticDataHelper.getDataFromCache('accessToken') }],
            callback: this.handleFetchResponse,
        }).submitRequest({
            errorHandler: this.handleFetchError,
        });
    };

    handleFetchResponse = (response) => {
        const data = JSON.parse(response);
        const items = data?.items || [];

        const estimatedDuration = {};
        const numberOfVideo = {};
        const numberOfCourse = {};
        const progressStatus = {};
        const lastConvertedModuleUrl = {};

        items.forEach(item => {
            estimatedDuration[item.id] = (item.data ?? []).reduce((sum, entry) => sum + (entry.estimatedDuration || 0), 0);
            numberOfVideo[item.id] = item.data?.filter(x => x.formatType === ReelFormatTypeConstants.VIDEO).length || 0;
            numberOfCourse[item.id] = item.data?.filter(x => x.formatType === ReelFormatTypeConstants.COURSEWARE).length || 0;

            progressStatus[item.id] = "";
            lastConvertedModuleUrl[item.id] = "";

            switch (item.progressStatus) {
                case ReelProgressStatusConstants.Generating:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatusGenerating')
                    lastConvertedModuleUrl[item.id] = "";
                    break;
                case ReelProgressStatusConstants.Converting:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatusConverting')
                    lastConvertedModuleUrl[item.id] = "";
                    break;
                case ReelProgressStatusConstants.Converted:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatusConverted')
                    lastConvertedModuleUrl[item.id] = item.lastConvertedModuleUrl;
                    break;
                case ReelProgressStatusConstants.Failed:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatusFailed')
                    lastConvertedModuleUrl[item.id] = "";
                    break;
                case ReelProgressStatusConstants.GenerationPending:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatuGenerationPending')
                    lastConvertedModuleUrl[item.id] = "";
                    break;
                case ReelProgressStatusConstants.Generated:
                    progressStatus[item.id] = S.getLocaleText('contentGeneration.progressStatusGenerated')
                    lastConvertedModuleUrl[item.id] = "";
                    break;
                default:
                    progressStatus[item.id] = ""
                    lastConvertedModuleUrl[item.id] = "";
            }
        });

        this.setState({
            contents: items.filter(x => x.courseName !== "" || x.courseName),
            continuationToken: data?.continuationToken,
            loadingState: items.length > 0 ? FETCHED_AND_AVAILABLE : FETCHED_BUT_EMPTY,
            estimatedDuration: estimatedDuration,
            numberOfVideo: numberOfVideo,
            numberOfCourse: numberOfCourse,
            progressStatus: progressStatus,
            lastConvertedModuleUrl: lastConvertedModuleUrl
        });
    };

    handleFetchError = (err) => {
        this.setState({ exception: err.message });
    };

    goToLastConvertedModule = (id) => {
        Skilltron.app.AppHelper.navigateToUrl(this.state.lastConvertedModuleUrl[id]);
    };

    showContentGenerationMicroExperienceView = () => {
        Skilltron.app.AppHelper.navigateToUrl('/trainer/contentGeneration');
    };

    editContentGenerationMicroExperienceView = (itemId, isExternalContent) => {
        if (!isExternalContent)
            Skilltron.app.AppHelper.navigateToUrl(`/trainer/contentGeneration?documentId=${itemId}`);
        else
            window.open(`${easyGeneratorUrl}${itemId}`);
    };

    onSearchChange = (e) => {
        this.setState({ searchText: e.target.value });
    }

    onSearchClear = () => {
        this.setState({
            searchText: ''
        })
    }

    onChangeFilter = (selectedListType) => {
        this.setState({
            listingTypeToDisplay: selectedListType
        })
    }

    // add debounce for DisprzSearchBar along with pagination to improve performance
    renderTopSection = () => (
        <div className='top-section'>
            <div className='search-and-dropdown'>
                <DisprzSearchBar
                    value={this.state.searchText}
                    data-testid="search-bar-container"
                    uniqueId='1750078700604'
                    onChange={this.onSearchChange}
                    onClear={this.onSearchClear}
                    onSearch={() => {}}
                />
                <SelectControl className={`dropdown-container`}
                                placeholder={S.getLocaleText("trainerView.sortOptions.sortByLabel")}
                                value={this.state.listingTypeToDisplay?.value ?? LIST_TYPE.ONLY_ME}
                                options={this.getListingTypes()}
                                onChange={this.onChangeFilter}
                                clearable={false}
                                searchable={false}
                                aria-expanded={false}
                                disabled={false}
                />
            </div>
            <div className='button-container' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'button')}>{this.renderContentGenerationButton()}</div>
        </div>
    );

    renderEmptyView = () => (
        <div className='empty-section'>
            <img src='Images\contentGeneration\empty-screen-image.svg' alt='Empty Screen Image' />
            <div className='empty-section-message' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'empty-section-message')}>
                <span>{S.getLocaleText('contentGeneration.emptyScreenMessage1')}</span>
                <span>{S.getLocaleText('contentGeneration.emptyScreenMessage2')}</span>
                <span>{S.getLocaleText('contentGeneration.emptyScreenMessage3')}</span>
            </div>
        </div>
    );

    renderSearchResultEmptyView = () => (
        <div className='empty-section'>
            <img src='Images/NoResultsFound.svg' className='search-empty-img' alt=' Search Result Empty Screen Image' />
            <div className='empty-section-message' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1750401065714, 'empty-section-message')}>
                <span>{S.getLocaleText('contentGeneration.searchEmptyScreenMessage')}</span>
            </div>
        </div>
    );

    renderContentGenerationButton = () => {
        const { user } = this.props;
        const isContentAuthoringEnabled = user.getPlatformModuleConfiguration().isContentAuthoringEnabled();
        return isContentAuthoringEnabled ? (
            <AppButton
                buttonLabel={S.getLocaleText('contentGeneration.createContentLabel')}
                buttonCls='btn-create-content'
                buttonIconCls='create-content-btn-icon-16'
                buttonIconCtrCls='icon-create-content'
                isNewIcon
                clickHandler={this.showContentGenerationMicroExperienceView}
            />
        ) : null;
    };

    getFilteredContent = () => {
        const { contents, searchText } = this.state;
        const lowerSearch = searchText.trim().toLowerCase();
        if (!lowerSearch) return contents;

        return contents.filter(item =>
            (item.courseName || '').toLowerCase().includes(lowerSearch)
        );
    };

    renderGeneratedContentList = () => {

        const { searchText } = this.state;
        const isSearching = searchText.trim().length > 0;
        const filteredContents = this.getFilteredContent();

        if (isSearching && filteredContents.length === 0) {
            return this.renderSearchResultEmptyView();
        }
        return (
            <div className='items-container'>
                {filteredContents?.map((item) => {
                    const isExternalContent = item.featureName === "EasyGenerator"
                    return (
                        <div className='item-content' key={item.id} onClick={() => this.editContentGenerationMicroExperienceView(item.id, isExternalContent)} data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'items')}>
                            <div className="item-details">
                                <span className='item-title' data-full-title={item.courseName || S.getLocaleText('contentGeneration.defaultContentCourseName')} data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'title')}>{item.courseName || S.getLocaleText('contentGeneration.defaultContentCourseName')}</span>
                                {
                                    (this.state.progressStatus[item.id] === S.getLocaleText('contentGeneration.progressStatusGenerated') ||
                                        this.state.progressStatus[item.id] === S.getLocaleText('contentGeneration.progressStatusConverting') ||
                                        this.state.progressStatus[item.id] === S.getLocaleText('contentGeneration.progressStatusConverted')) &&
                                    <div className='item-duration' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'duration')}>
                                        <AppIcon iconCls='content-stopwatch-icon' ctrCls='stopwatch-icon' isNewIcon />
                                        <span className='item-duration-text' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'duration-text')}>
                                            {S.getLocaleText('contentGeneration.contentDurationText').replace('${0}', this.state.estimatedDuration[item.id])}
                                        </span>
                                    </div>
                                }
                                <div
                                    className={`item-status ${this.state.lastConvertedModuleUrl[item.id] ? 'clickable' : 'not-clickable'}`}
                                    onClick={(e) => {
                                        e.stopPropagation();
                                        if (this.state.lastConvertedModuleUrl[item.id]) {
                                            this.goToLastConvertedModule(item.id);
                                        }
                                    }}
                                    data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'status-link')}
                                >
                                    {
                                        this.state.progressStatus[item.id] !== S.getLocaleText('contentGeneration.progressStatusGenerated') &&
                                        <span
                                            className={`item-status-text ${getProgressStatusClass(this.state.progressStatus[item.id])}`}
                                            data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'status-text')}
                                        >
                                            {this.state.progressStatus[item.id]}
                                            {this.state.progressStatus[item.id] === S.getLocaleText('contentGeneration.progressStatusFailed') && <span className='tooltip-container-failure'>
                                                <SkilltronUI.util.Tooltip
                                                    position={Skilltron.model.PositionTypes.BOTTOM}
                                                    ctrCls={'tooltip-dark'}
                                                    message={`${S.getLocaleText('contentGeneration.checkInboxMessage')}`}>
                                                    <div className='tooltip-flex-failure' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1743501786661, 'info-icon')}>
                                                        <AppIcon iconCls='content-info-icon' ctrCls='info-icon' isNewIcon />
                                                    </div>
                                                </SkilltronUI.util.Tooltip>
                                            </span>}
                                        </span>
                                    }
                                </div>
                            </div>
                            <div className='item-action-details'>
                                {!isExternalContent && <div className='tooltip-container-video'>
                                    <SkilltronUI.util.Tooltip
                                        position={Skilltron.model.PositionTypes.BOTTOM}
                                        ctrCls={'tooltip-dark'}
                                        message={`${S.getLocaleText('contentGeneration.video')}: ${this.state.numberOfVideo[item.id] || 0}`}>
                                        <div className='tooltip-flex-video' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'video-icon')}>
                                            <AppIcon iconCls='content-video-icon' ctrCls='video-icon' isNewIcon />
                                            <span className='item-text'>{this.state.numberOfVideo[item.id] || 0}</span>
                                        </div>
                                    </SkilltronUI.util.Tooltip>
                                </div>}
                                {!isExternalContent && <div className='tooltip-container-course'>
                                    <SkilltronUI.util.Tooltip
                                        position={Skilltron.model.PositionTypes.BOTTOM}
                                        ctrCls={'tooltip-dark'}
                                        message={`${S.getLocaleText('contentGeneration.slideShow')}: ${this.state.numberOfCourse[item.id] || 0}`}>
                                        <div className='tooltip-flex-course' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'course-icon')}>
                                            <AppIcon iconCls='content-course-icon' ctrCls='course-icon' isNewIcon />
                                            <span className='item-text'>{this.state.numberOfCourse[item.id] || 0}</span>
                                        </div>
                                    </SkilltronUI.util.Tooltip>
                                </div>}
                                {isExternalContent && <div
                                    className='item-action'
                                    data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'external-icon')}
                                >
                                    <SkilltronUI.util.Tooltip
                                        position={Skilltron.model.PositionTypes.BOTTOM}
                                        ctrCls={'tooltip-dark'}
                                        message={S.getLocaleText('contentGeneration.externalContent')}>
                                        <div className='tooltip-flex-course' data-dz-unique-id={S.getLocaleText('contentGeneration.key').format(1733752926259, 'course-icon')}>
                                            <AppIcon iconCls='external-content-icon' isNewIcon />
                                        </div>
                                    </SkilltronUI.util.Tooltip>
                                </div>
                                }
                            </div>
                        </div>
                    )
                })}
            </div>
        );
    }

    renderContentLoader = () => {
        return (
            <div className={'loading-mask'}>
                <div className='loader' />
                <div className='message'>{S.getLocaleText('contentGeneration.loadingContents')}</div>
            </div>
        );
    };

    renderViewBasedOnLoadingState = () => {
        switch (this.state.loadingState) {
            case FETCHING:
                return this.renderContentLoader();
            case FETCHED_AND_AVAILABLE:
                return this.renderGeneratedContentList();
            case FETCHED_BUT_EMPTY:
                return this.renderEmptyView();
        }
    }

    render() {
        return (
            <div className='ai-content-container'>
                {this.renderTopSection()}
                {this.renderViewBasedOnLoadingState()}
            </div>
        );

    }
}

export default ContentGenerationView;
