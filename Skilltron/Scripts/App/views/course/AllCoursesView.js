Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.course");

SkilltronUI.view.course.AllCoursesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        canDisplayEnrolledCourses: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            canDisplayEnrolledCourses: false
        };
    },

    getInitialState: function () {
        return {
            groupedCourses: null,
            showCoverbg: true
        };
    },

    componentDidMount: function () {
        var me = this;
        var getAllCoursesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getCourseExplorationDataForLearner"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var coursesData = JSON.parse(responseText), courses = [];
                coursesData.forEach(function (courseData) {
                    var course = new Skilltron.model.Course(courseData);
                    course.isEnrolled = courseData.isEnrolled;
                    if (this.props.canDisplayEnrolledCourses || !courseData.isEnrolled) {
                        courses.push(course);
                    }
                }, me);

                var groupedCourses = courses.groupBy(function (item) {
                    return item.programName;
                });

                me.setState({
                    loadingState: groupedCourses.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    groupedCourses: groupedCourses
                });
            }
        });
        getAllCoursesOperation.submitRequest();
    },

    showFetchingMessage: function () {
        var msg = this.props.canDisplayEnrolledCourses ?
            S.getLocaleText("allCoursesView.fetchInProgress.allCoursesMessage") :
            S.getLocaleText("allCoursesView.fetchInProgress.otherCoursesMessage");
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                            iconCls="icon-skill-loading"
                                            displayMsg={msg}/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                        iconCls="icon-skill-loading"
                                        displayMsg={S.getLocaleText("allCoursesView.noCoursesMessage")}/>);
    },

    showData: function () {
        var toRender = this.state.groupedCourses.map(function (courseGroup) {
            var programId = courseGroup.values[0].programId;
            // re-using ProgramWithSkillsView here to show courses grouped by program
            return (
                <SkilltronUI.view.skills.ProgramWithSkillsView key={programId}
                                                               user={this.props.user}
                                                               userContext={this.props.userContext}
                                                               skills={courseGroup.values}
                                                               isExpandedByDefault={true}
                                                               programName={JSON.parse(courseGroup.key)}
                                                               onCourseSelection={this.openCourseUrl}/>
            );
        }, this);

        return (
            <Scrollbars onUpdate={this.onScrollFrame} className={"other-courses-ctr position-relative " + this.props.ctrCls}>
              <div className="cover-bg-ctr">
                <div className={"overlay-bg {0}".format(this.state.showCoverbg ? "" : "no-bg")}>
                  <div className="main-heading">{'Available {0}'.format(S.getLocaleText("common.courses"))}</div>
                  <div className="sub-heading">{'Check out our other {0}. Click on a {1} to explore it in detail'.format(S.getLocaleText("common.courses"), S.getLocaleText("common.course"))}</div>
                </div>
              </div>
              {this.renderListing()}
            </Scrollbars>);
    },

    onScrollFrame: function(values) {
      if(values.scrollTop >= 60){
        if(this.state.showCoverbg){
          this.setState({
            showCoverbg: false
          });
        }
      }else{
        if(!this.state.showCoverbg){
          this.setState({
            showCoverbg: true
          });
        }
      }
    },

    renderListing: function(){
      var listingElements = this.state.groupedCourses.map(function(courseGroup){
            return (
              <div className="listing-element-ctr">
                <SkilltronUI.view.exploration.ExplorableItemsGroupHeader
                        ctrCls="program-with-skills"
                        headingText={S.getLocaleText("mySkillsView.messages.skillsUnderProgram")}
                        groupName={courseGroup.key.split('\"')[1]}
                        groupItemIconCls="icon-skill-loading"
                        groupItemCount={courseGroup.values.length}/>
                  <Scrollbars className="course-list-ctr">
                    {
                      courseGroup.values.map(function(course){
                        return this.renderListElement(course);
                      }, this)
                    }
                  </Scrollbars>
               </div>);
          }, this);
      var renderUI = (
        <div className="listing-ctr">
          {listingElements}
        </div>
      );

      return renderUI;
    },

    renderListElement: function(course){

      var background = {
        backgroundImage: 'url({0})'.format(course.imageUrl)
      };
      var url = !course.courseUrl ? {} : {target: "_blank", href:course.courseUrl} ;
      return (
        <a className="course-listing-element" style={background} {...url}>
          <div className="course-name" title={course.name}>{course.name}</div>
        </a>
      )
    },

    openCourseUrl: function (courseItem) {
        if (courseItem.courseUrl) {
            window.open(courseItem.courseUrl);
        }
    }

});
