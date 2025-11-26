import React, { Component } from "react";
import LIST_TYPE from "../../../model/searchAndFilter/ListType";
import {
    setFetchingNewData,
    setListParams,
    setScrollTop
} from "../../../redux/actions/searchAndFilter/SearchAndFilterActions";
import { connect } from "react-redux";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";
import TRAINER_LIST_SCREEN_TYPE from "../../../model/searchAndFilter/TrainerListScreenType";
import ListLoader from "../loader/components/ListLoader";
import { LoadingState } from "../../../model/enum/LoadingState";
import debounce from "lodash/debounce";

const withScrollList = (WrapperComponent, screen) => {
    class WithScrollList extends Component {
        constructor(props) {
            super(props);
            this.scrollBarRef = null;
            this.containerRef = null;
            this.onWindowResizeDebounced = debounce(this.onWindowResize, 1000);
            this.previousWindowInnerWidth = window.innerWidth;
            this.previousWindowInnerHeight = window.innerHeight;
        }

        componentDidMount = () => {
            this.onGetAndSetListParams();
            window.addEventListener('resize', this.onWindowResizeDebounced);
        }

        componentWillUnmount() {
            this.onWindowResizeDebounced.cancel();
            window.removeEventListener('resize', this.onWindowResizeDebounced);
        }

        onWindowResize = () => {
            const isAllItemsLoaded = this.props[`${screen}s`]?.length === this.getTotalCount();
            const hasReachedEnd = this.scrollBarRef.getScrollHeight() - this.scrollBarRef.getScrollTop() - this.scrollBarRef.getClientHeight() < 50;
            const isWindowExpanded = (this.previousWindowInnerWidth < window.innerWidth) || (this.previousWindowInnerHeight < window.innerHeight);
            if (isWindowExpanded && !isAllItemsLoaded && hasReachedEnd) {
                this.onGetAndSetListParams();
                this.props.setFetchingNewData({ fetchingNewData: true });
                this.previousWindowInnerWidth = window.innerWidth;
                this.previousWindowInnerHeight = window.innerHeight;
            }
        }

        onGetAndSetListParams = () => {
            this.scrollBarRef?.scrollTop(this.props.scrollTop)
            const clientRect = this.containerRef.getBoundingClientRect();
            const listParams = ListWithFilterHelper.getListItemParams(screen);

            const itemsPerRow = Math.floor(clientRect.width / listParams.listItemWidth);
            const remainingWidth = clientRect.width - (itemsPerRow * listParams.listItemWidth);
            const horizontalPadding = Math.floor(remainingWidth / 2);
            const itemsPerColumn = Math.ceil((clientRect.height - listParams.listTop) / listParams.listItemHeight);

            // if height is multiple of list item height then we need to add one more row or scroll won't be visible
            const isMultiplierEdgeCase = clientRect.height % listParams.listItemHeight === 0;

            this.props.setListParams({
                horizontalPadding,
                itemsPerRow,
                itemsPerColumn: itemsPerColumn + (isMultiplierEdgeCase ? 1 : 0),
            })
        }

        onScroll = (event) => {
            this.props.setScrollTop({ scrollTop: event.target.scrollTop })
            const key = `${screen}s`;
            const isEndReached = event.target.scrollHeight - event.target.scrollTop - event.target.clientHeight < 50;
            if (!this.props.fetchingNewData && this.props[key]?.length < this.getTotalCount() && isEndReached) {
                this.props.setFetchingNewData({ fetchingNewData: true })
            }
        }

        getTotalCount = () => {
            const {
                listType,
                relevantCount,
                othersCount,
                totalCount,
                onlyMeCount,
                searchCount,
                includeFiltersInResponse,
                isFilterTriggered
            } = this.props;

            if (includeFiltersInResponse && !isFilterTriggered) {
                return this.getCountForModuleSearchResult();
            }
            if (searchCount > 0 || isFilterTriggered) {
                return searchCount;
            }
            switch (listType?.value) {
                case LIST_TYPE.RELEVANT_TO_ME:
                    return relevantCount;
                case LIST_TYPE.ONLY_ME:
                    return onlyMeCount;
                case LIST_TYPE.OTHERS:
                    return othersCount;
                case LIST_TYPE.ALL:
                    return totalCount;
                default:
                    return 0;
            }
        }

        getCountForModuleSearchResult = () => {
            switch (screen) {
                case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                    return this.props.programSearchCount;
                case TRAINER_LIST_SCREEN_TYPE.SKILL:
                    return this.props.skillSearchCount;
            }
        }

        renderLoadMoreSpinner = () => {
            if (this.props.fetchingNewData) {
                return <SkilltronUI.util.LoadingMore />;
            }
        }

        renderFetchingView = () => {
            const { includeFiltersInResponse, limit } = this.props;
            return (
                <ListLoader includeFiltersInResponse={includeFiltersInResponse} limit={limit} />
            )
        }

        renderDataView = () => {
            return (
                <Scrollbars ref={(element) => this.scrollBarRef = element} id='scrollBar' thumbMinSize={30}>
                    <div className="full-width"
                        style={{ padding: `0 32px` }}>
                        <WrapperComponent {...this.props} />
                        {this.renderLoadMoreSpinner()}
                    </div>
                </Scrollbars>
            )
        }

        render = () => {
            return (
                <div
                    ref={component => this.containerRef = component}
                    className={`full-height ${screen}-result-container {0}`.format(this.props?.includeFiltersInResponse ? "col-xs-9 include-filter-container" : "")}
                    onScroll={this.onScroll}>
                    {
                        this.props.loadingState === LoadingState.FETCHING ?
                            this.renderFetchingView() :
                            this.renderDataView()
                    }
                </div>
            )
        }
    }

    const mapStateToProps = state => {
        return state[screen]
    }

    const mapDispatchToProps = (dispatch) => ({
        setScrollTop: (data) => dispatch(setScrollTop(data, screen)),
        setFetchingNewData: (data) => dispatch(setFetchingNewData(data, screen)),
        setListParams: data => dispatch(setListParams(data, screen))
    })

    return connect(mapStateToProps, mapDispatchToProps)(WithScrollList);
}

export default withScrollList;
