Utils.namespace("Skilltron.model");

Skilltron.model.Lesson = (function () {
    var LessonClass = function (lessonData) {
        lessonData = lessonData || {};
        this.lessonId = lessonData.lessonId || 0;
        this.lessonName = lessonData.lessonName || "";
        this.isMasterLesson = lessonData.isMasterLesson === true;

        this.topicsCount = lessonData.topicsCount || 0;
        this.activitiesCount = lessonData.activitiesCount || 0;
    };

    Utils.extend(LessonClass.prototype, {
        isNew: function () {
            return this.lessonId === 0;
        },

        setLessonId: function (lessonId) {
            this.lessonId = lessonId;
        },

        setLessonName: function (lessonName) {
            this.lessonName = lessonName;
        }

    });

    return LessonClass;
})();

module.exports = Skilltron.model.Lesson;