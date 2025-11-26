Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CourseMetaDataView = React.createClass({
    propTypes: {
        courseData: React.PropTypes.object,
        program: React.PropTypes.object,
        isTeacher: React.PropTypes.bool,
        canUserManageStudents: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isTeacher: false,
            canUserManageStudents: false
        };
    },

    render: function () {
      var batchControlLink = this.props.canUserManageStudents && !Heuristix.support.isTablet() ?
          <a onClick={this.moveToBatchControl}>
              {S.getLocaleText("lessonPlanningView.lessonListing.manageStudentsButtonLabel")}
          </a> : null;
        var viewGradeLink = !Heuristix.support.isTablet() ? (
            <a onClick={this.moveUserToGradebook}>
                View Gradebook
            </a>) : null;

        return (
            <div className="course-detail-container">
                <div className="course-image"
                     style={{backgroundImage: "url('{0}')".format(this.props.courseData.getPosterImage())}}>
                </div>
                <div className="summary-text text-uppercase">
                    <span className="course-data-name">{this.props.courseData.name}</span>
                    {batchControlLink}
                    {viewGradeLink}
                </div>
                {this.displayMoreOptions()}
            </div>);
    },

    displayMoreOptions: function () {
        if(!Heuristix.support.isTablet()){
            return "";
        }
        var optionsItems = [
            {
                value: "viewGradebook",
                displayValue: 'View Gradebook',
                iconCls: "icon-view2"
            }

        ];
        if(this.props.canUserManageStudents) {
            optionsItems.push(
                {
                    value: "manageStudent",
                    displayValue: S.getLocaleText("lessonPlanningView.lessonListing.manageStudentsButtonLabel"),
                    iconCls: "icon-peers"
                }
            );
        }
        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };
        var displayRenderer = function () {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls="icon-more"/>
                </div>
            );
        };

        return (
            <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="lesson-planning-options-dropdown course-level-dropdown"
                                       valueRenderFunction={optionRenderer}
                                       displayTriggerRenderer={displayRenderer}
                                       onSelect={this.triggerLessonManipulationOption}
                                       items={optionsItems}/>
        );
    },

    triggerLessonManipulationOption: function (selectedOption) {
        switch (selectedOption.value) {
            case "viewGradebook":
                this.moveUserToGradebook();
                break;
            case "manageStudent":
                this.moveToBatchControl();
                break;
            default:

        }
    },




    moveToBatchControl: function () {
        Skilltron.app.AppHelper.navigateToUrl("/course/batchcontrol/{0}".format(this.props.courseData.courseId));
    },

    moveUserToGradebook: function () {
        Skilltron.app.AppHelper.navigateToUrl("/gradeBook/{0}/{1}".format(this.props.program.programId, this.props.courseData.courseId));
    }

});
