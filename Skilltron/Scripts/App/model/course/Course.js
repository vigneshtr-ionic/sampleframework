Utils.namespace("Skilltron.model");

Skilltron.model.Course = (function () {
    var CourseClass = function (courseData) {
        courseData = courseData || {};
        this.courseId = courseData.courseId || 0;
        this.name = courseData.name || "";
        this.programId = courseData.programId || 0;
        this.programName = courseData.programName || "";
        this.courseUrl = courseData.courseUrl || "";
        this.imageUrl = courseData.imageUrl || "Images/EmptySkillPoster.png";

        this.canEnrolUsers = courseData.canEnrolUsers === true;

        this.learnersCount = courseData.learnersCount || 0;
        this.lessonsCount = courseData.lessonsCount || 0;
        this.batchesCount = courseData.batchesCount || 0;
        this.batchEndDate = courseData.batchEndDate;
        this.userEndDate = courseData.userEndDate;
        this.batchName = courseData.batchName || "";
    };

    Utils.extend(CourseClass.prototype, {
        isNew: function () {
            return this.courseId === 0;
        },

        setCourseId: function (courseId) {
            this.courseId = courseId;
        },

        setName: function (name) {
            this.name = name;
        },

        setImageUrl: function (imageUrl) {
            this.imageUrl = imageUrl;
        },

        getPosterImage: function () {
            //return this.imageUrl;
            return Skilltron.app.SimpleFileHelper.getPosterImageUrl(this.imageUrl);
        },

        isUserEnrolmentAllowed: function () {
            return this.canEnrolUsers;
        },

        isRestrictedForStudent:function () {
            if(this.batchEndDate === null && this.userEndDate === null){
                return false;
            }else{
                var ultimateEndDate = this.getEndDate();
                return (moment(ultimateEndDate).isBefore(moment()))
            }
        },

        getEndDate:function(){
            var endDate = this.userEndDate || this.batchEndDate;
            // if(this.userEndDate === null){
            //     endDate = this.batchEndDate;
            // }else{
            //     endDate = this.userEndDate;
            // }
            return endDate;
        },

        isSelected: function () { // Method needed for Other Courses UI
            return false;
        },

        isAlreadyEnrolled: function () { // Method needed for Other Courses UI
            return false;
        }

    });

    return CourseClass;
})();

module.exports = Skilltron.model.Course;
