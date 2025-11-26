Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.RankingModelItem = (function () {
    var RankingModelItem = function (rankingData) {
        rankingData = rankingData || {};
        this.id = rankingData.skillId || 0;
        this.name = rankingData.name || "";
        this.value = rankingData.countValue || 0;
    };
    return RankingModelItem;
})();

module.exports = Skilltron.model.analytics.RankingModelItem;