import React, { Component, PropTypes } from 'react';
import { getJoinQueryString } from "../../AppHelper";

const { FETCHED_AND_AVAILABLE, FETCHED_BUT_EMPTY, FETCHING } = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates;
class ClassroomInstructorListView extends Component {

    constructor(props) {
        super(props);
        this.descriptionRef = [];
        this.scrollbarRef = null;
        this.state = {
            offset: 0,
            isTruncated: false,
            fetchingNewData: true,
            instructorList: [],
            loadingState: FETCHING
        }
    }

    componentDidMount () {
        this.getInstructorList();
    }

    handlePaginationOnScroll = (frame) => {
        const { isTruncated, fetchingNewData } = this.state;
        const isToFetchMore = frame.top >= 0.9 && isTruncated && !fetchingNewData;
        if (isToFetchMore) {
            this.setState({
                fetchingNewData: true
            }, () => this.getInstructorList())
        }
    }

    getInstructorList = () => {
        const paramString = this.getParamString();
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl(`api/classroom/modules/${this.props.moduleId}/batches/instructors?${paramString}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: (response) => {
                const data = JSON.parse(response || '{}');
                const fetchCount = 10;
                const { instructorList, offset } = this.state;
                let instrctorInfoList = [...instructorList, ...data.instructorsInformation];
                this.setState({
                    instructorList: instrctorInfoList,
                    isTruncated: data?.isTruncated,
                    offset: offset + fetchCount,
                    loadingState: instrctorInfoList.length > 0 ? FETCHED_AND_AVAILABLE : FETCHED_BUT_EMPTY,
                    fetchingNewData: false,
                }, () => this.updateSeeMoreOptionVisibility())
            }
        }).submitRequest();
    }

    getParamString = () => {
        const params = {
            offset: this.state.offset,
            fetchCount: 10
        }
        return getJoinQueryString(params);
    }

    updateSeeMoreOptionVisibility = () => {
        // Add class to description if the text crossed two lines to show see more option
        // If the text has not crossed 2 lines, dont have to show see more option
        this.descriptionRef?.forEach(descRef => {
            if (descRef) {
                const lineHeight = parseInt(window.getComputedStyle(descRef).lineHeight);
                const height = descRef.clientHeight;
                const canShowSeeMore = height > lineHeight * 2;
                if (canShowSeeMore) {
                    descRef.classList.add("crossed-two-lines")
                }
            }
        })
    }

    renderProfilePicture = (instructor) => {
        const { profilePic, displayName } = instructor;
        const textToShow = Skilltron.model.User.getProfileAlias(displayName);
        return (
            <span className={`profile-pic`}>
                {profilePic ? <img src={profilePic} /> : textToShow}
            </span>
        )
    }

    renderSeeMoreOption = (description) => {
        return (
            <SkilltronUI.util.Tooltip
                message={description}
                ctrCls={"black-tooltip profile-desc-tooltip"}
                containerRef={this.scrollbarRef?.refs?._scrollbars?.container}
                dynamicPosition={true}
            >
                <span className='see-more'>{S.getLocaleText("common.seeMoreLabel")}</span>
            </SkilltronUI.util.Tooltip>
        )
    }

    renderDescription = (description, id) => {
        return (
            <div className='profile-description-ctr'>
                <div className={`profile-description`}>
                    <div ref={ref => this.descriptionRef[id] = ref}>{description}</div>
                    {this.renderSeeMoreOption(description)}
                </div>
            </div>
        )
    }

    renderProfileInfo = (instructor) => {
        const { displayName, headline, profileDescription, id } = instructor;
        const trimHeadLine = headline?.trim();
        const trimDescription = profileDescription?.trim();
        return (
            <div className='profile-info'>
                <h4 className='profile-name'>{displayName}</h4>
                {trimHeadLine && <h4 className='profile-headline'>{headline}</h4>}
                {trimDescription && this.renderDescription(profileDescription, id)}
            </div>
        )
    }

    renderInstructorCardList = () => {
        const instructorCardList = this.state.instructorList.map(
            (instructor) => {
                const { headline, profileDescription } = instructor;
                const trimHeadLine = headline?.trim();
                const trimDescription = profileDescription?.trim();
                const alignTopCls = trimHeadLine && trimDescription ? "align-top" : "";
                return (
                    <div className={`profile-details-ctr ${alignTopCls}`} key={instructor.id}>
                        {this.renderProfilePicture(instructor)}
                        {this.renderProfileInfo(instructor)}
                    </div>
                )
            }
        )
        return (
            <div className='classroom-instructors-list'>
                {instructorCardList}
            </div>
        )
    }

    renderEmptyView = () => {
        return (
            <div className='instructor-empty-view'>
                <AppIcon iconCls="instructor-empty-image" isNewIcon={true} />
            </div>
        )
    }

    renderLoadingSpinner = (ctrCls) => {
        return <div className={`spinner-container ${ctrCls}`}>
            <div className="loading-spinner"/>
        </div>
    }

    renderViewBasedOnLoadingState = () => {
        switch (this.state.loadingState) {
            case FETCHING:
                return this.renderLoadingSpinner();
            case FETCHED_AND_AVAILABLE:
                return this.renderInstructorCardList();
            case FETCHED_BUT_EMPTY:
                return this.renderEmptyView();
        }
    }

    render () {
        const { fetchingNewData, loadingState } = this.state;
        return  <Scrollbars
            ref={ref => this.scrollbarRef = ref}
            className={"module-body-scrollbar"}
            onScrollFrame={this.handlePaginationOnScroll}
        >
            {this.renderViewBasedOnLoadingState()}
            {(fetchingNewData && loadingState !== FETCHING) && this.renderLoadingSpinner("fetching-spinner")}
        </Scrollbars>
    }
}


ClassroomInstructorListView.propTypes = {
    moduleId: PropTypes.number
}

ClassroomInstructorListView.defaultProps = {
    moduleId: 0
}


export default ClassroomInstructorListView;