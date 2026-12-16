require "test_helper"

class StudentTest < ActiveSupport::TestCase
  test "score is base plus active incident points only" do
    assert_equal BigDecimal("9.80"), students(:ana).score
    assert_equal BigDecimal("10.0"), students(:bruno).score
  end

  test "with_score matches score" do
    ana = Student.with_score.find(students(:ana).id)
    assert_equal students(:ana).score, ana.display_score
  end

  test "search by name or registration" do
    assert_includes Student.search("souza"), students(:ana)
    assert_includes Student.search("1002"), students(:bruno)
    assert_not_includes Student.search("souza"), students(:bruno)
  end
end
