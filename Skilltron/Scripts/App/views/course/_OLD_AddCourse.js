Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.AddCourseView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        onCreate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            courseData: new Skilltron.model.Course()
        }
    },

    render: function () {
        var ctrCls = "col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6 " +
            "data-input-form skills-details-input-form v-span-viewport-below-top-bar";
        var canCreate = this.state.courseData.name.length > 0  ;
        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">{S.getLocaleText("coursesView.creation.heading")}</div>
                <SkilltronUI.util.ExpandingTextArea rows="1" placeholder={S.getLocaleText("coursesView.creation.courseNameField")}
                                                    ctrCls="input-item" onChange={this.onNameChange}
                                                    isRequired={true} value={this.state.courseData.name} focused={true}/>
                <SkilltronUI.util.RequiredField ctrCls="input-item">
                    <SkilltronUI.util.ImageSelectorAndCropper label={S.getLocaleText("coursesView.creation.imageInputField")}
                                                              onReady={this.setCourseImage}
                                                              defaultImageUrl = {this.state.courseData.imageUrl}
                                                              onSelectionCancelled={this.removeCourseImage} />
                </SkilltronUI.util.RequiredField>
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.cancelButton"
                               buttonCls="secondary-button text-uppercase" buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel} />
                    <AppButton buttonLabel="common.createButton"
                               buttonCls="action text-uppercase" buttonIconCls="icon-add"
                               clickHandler={this.createCourse} disabled={!canCreate}/>
                </div>
            </div>);
    },

    onNameChange: function (newText) {
        var courseData = this.state.courseData;
        courseData.setName(newText);
        this.setState({
            courseData: courseData
        });
    },

    setCourseImage: function (courseImageDataUrl) {
        var courseData = this.state.courseData;
        courseData.setImageUrl(courseImageDataUrl);
        this.setState({
            courseData: courseData
        });
    },

    removeCourseImage: function () {
        this.setCourseImage("");
    },

    createCourse: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("coursesView.creation.creationInProgress")});

        var me = this;

        if (this.state.courseData.imageUrl == "") {
            this.setCourseImage(Skilltron.model.Course.defaultImageUrl);
        }
        var courseToCreate = Utils.extend({batchName: "Batch 1"}, this.state.courseData);

        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/Courses/manageCourses"),
            parameterString: JSON.stringify(courseToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var courseId = JSON.parse(data);
                me.state.courseData.setCourseId(courseId);
                Skilltron.app.AppHelper.navigateToUrl("/teacher/courses");
            }
        });
        createModuleOperation.submitRequest();
    }
});