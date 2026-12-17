require File.expand_path(::File.dirname(__FILE__) + '/../lib/xml/smart')
require File.expand_path(::File.dirname(__FILE__) + '/smartrunner.rb')
require 'tmpdir'

class TestCreate < Minitest::Test
  def test_create
    # When a string as second paramter is provided, then a empty
    # xml file is created if it not exists. A block has to be supplied
    #
    # XML::Smart.modify(FILE,STRING) {}             ... create file if !exist?
    # XML::Smart.modify(FILE) {}                    ... just open file change and write back (LOCKTIMEOUT defaults to 7)

    File.unlink ::File.dirname(__FILE__) + "/EXAMPLE.tmp.xml" rescue nil
    t1 = Thread.new do
      XML::Smart.modify(::File.dirname(__FILE__) + "/EXAMPLE.tmp.xml","<elements/>") { |doc|
        doc.root.add("element","Thread 1")
        sleep 1
      }
    end
    t2 = Thread.new do
      sleep 0.5
      XML::Smart.modify(::File.dirname(__FILE__) + "/EXAMPLE.tmp.xml","<elements/>") { |doc|
        doc.root.add("element","Thread 2")
      }
    end
    t1.join
    t2.join

    assert(XML::Smart.open(::File.dirname(__FILE__) + "/EXAMPLE.tmp.xml").root.to_s == XML::Smart.open(::File.dirname(__FILE__) + "/EXAMPLE.tmp.xml.test").root.to_s)
  end

  def test_create_failing_block
    # When the closure fails, then no empty file is left behind
    Dir.mktmpdir do |dir|
      fname = File.join(dir,"new.xml")

      assert_output(/failed/) do
        assert_raises(XML::Smart::Error) do
          XML::Smart.modify(fname,"<elements/>") { |doc| raise "failed" }
        end
      end
      refute(File.exist?(fname))

      # Somebody already waiting for the file still gets to write it
      assert_output(/failed/) do
        t1 = Thread.new do
          assert_raises(XML::Smart::Error) do
            XML::Smart.modify(fname,"<elements/>") { |doc| sleep 0.5; raise "failed" }
          end
        end
        t2 = Thread.new do
          sleep 0.2
          XML::Smart.modify(fname,"<elements/>") { |doc| doc.root.add("element","Thread 2") }
        end
        t1.join
        t2.join
      end
      assert_equal("Thread 2",XML::Smart.open(fname).find("string(/elements/element)"))
    end
  end
end
