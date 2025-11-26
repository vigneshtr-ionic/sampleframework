Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EducationCertificatesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            courses: [],
            selectedCourseId: 0
        };
    },

    componentDidMount: function () {
        var me = this;
        var getCoursesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getAllSkills"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                var selectedCourseId = 0,
                    loadingState = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
                if (result.length > 0) {
                    selectedCourseId = result[0].skillId;
                    loadingState = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
                }
                me.setState({
                    courses: result,
                    selectedCourseId: selectedCourseId,
                    loadingState: loadingState
                });
            }
        });
        getCoursesOperation.submitRequest();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"certificates-view "}
                                               displayMsg={S.getLocaleText("coursesView.certification.fetchingMessage")}
                                               displayAddBtn={false}/>
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"certificates-view "}
                                               displayMsg={S.getLocaleText("coursesView.certification.emptyMessage")}
                                               displayAddBtn={false}/>
    },

    showData: function () {
        return <Scrollbars className="full-height certificates-view-ctr" autoHide>
            <div className={"certificates-view"}>
                <div className={"courses-selection-container"}>
                    <div className={"heading-part"}>
                        {S.getLocaleText("coursesView.certification.courseSelectorLabel")}
                    </div>
                    <div className={"course-selector"}>
                        {this.renderCourseSelector()}
                    </div>
                </div>
                <div className={"course-certificate-section"}>
                    <SkilltronUI.view.admin.CourseCertificatesView key={this.state.selectedCourseId}
                                                                   selectedCourseId={this.state.selectedCourseId}
                                                                   userContext={this.props.userContext}
                                                                   user={this.props.user}/>
                </div>
            </div>
        </Scrollbars>
    },

    renderCourseSelector: function () {
        var options = this.state.courses.map(function (course) {
            return {
                label: course.name,
                value: course.skillId
            };
        });
        return <SelectControl
            value={this.state.selectedCourseId}
            searchable={true}
            clearable={false}
            options={options}
            onChange={this.updateCourseSelection}
        />
    },

    updateCourseSelection: function (selectedCourse) {
        this.setState({
            selectedCourseId: selectedCourse.value
        });
    }

});
