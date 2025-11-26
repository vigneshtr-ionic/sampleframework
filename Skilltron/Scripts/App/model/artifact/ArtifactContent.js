Utils.namespace("Skilltron.model");

Skilltron.model.ArtifactContent = (function () {

    var getArtifactHTML = function (artifactData) {
        var articleHtml;
        switch (artifactData.source) {
            case "forbes":
            case "fb":
                articleHtml = artifactData.content_raw.replace(/progressive-image/g, 'img').replace(/data-src/g,'src');
                break;
            case "mckinsey":
                articleHtml = artifactData.content_raw.replace(/<source/g, '<img').replace(/\/~/g, "https://www.mckinsey.com/~");
                break;
            default:
                articleHtml = artifactData.content_raw;
                break;
        }
        return articleHtml;
    };

    return getArtifactHTML;

})(Skilltron.model.skill.LearnerSkillModule);

module.exports = Skilltron.model.ArtifactContent;
